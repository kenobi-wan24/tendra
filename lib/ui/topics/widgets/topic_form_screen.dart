import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tendra/domain/models/exam.dart';
import 'package:tendra/domain/models/topic.dart';
import 'package:tendra/domain/validation/validators.dart';
import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/ui/empty_state.dart';
import 'package:tendra/ui/core/ui/form_widgets.dart';
import 'package:tendra/ui/core/ui/screen_header.dart';
import 'package:tendra/ui/core/ui/tendra_button.dart';
import 'package:tendra/ui/exams/view_models/exams_view_model.dart';
import 'package:tendra/ui/topics/view_models/topic_form_view_model.dart';
import 'package:tendra/ui/topics/view_models/topics_view_model.dart';

/// Add / Edit Topic form (Figma S16) — the CREATE and UPDATE parts of the
/// Study Topic CRUD feature.
///
/// With a [topicId] the form edits that topic (fields are pre-filled);
/// without one it creates a new topic in the exam.
class TopicFormScreen extends ConsumerWidget {
  const TopicFormScreen({super.key, required this.examId, this.topicId});

  final String examId;
  final String? topicId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final exam = ref.watch(examByIdProvider(examId)).value;

    // Adding: show the empty form straight away.
    if (topicId == null) return _TopicForm(examId: examId, exam: exam);

    // Editing: wait for the topic, then fill the form with its values.
    final topics = ref.watch(topicsViewModelProvider(examId));
    return topics.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (_, _) => const _TopicMissing(
        message: 'This topic could not be loaded. Go back and try again.',
      ),
      data: (list) {
        final topic = list.where((t) => t.id == topicId).firstOrNull;
        if (topic == null) {
          return const _TopicMissing(
            message: 'This topic no longer exists. It may have been deleted.',
          );
        }
        return _TopicForm(
          key: ValueKey(topic.id),
          examId: examId,
          exam: exam,
          initial: topic,
        );
      },
    );
  }
}

class _TopicForm extends ConsumerStatefulWidget {
  const _TopicForm({
    super.key,
    required this.examId,
    required this.exam,
    this.initial,
  });

  final String examId;
  final Exam? exam;

  /// The topic being edited, or null when adding.
  final Topic? initial;

  @override
  ConsumerState<_TopicForm> createState() => _TopicFormState();
}

class _TopicFormState extends ConsumerState<_TopicForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _noteController;
  late final TextEditingController _minutesController;
  /// Null means "Not rated" (confidence is optional, DEC-001 M12).
  TopicConfidence? _confidence;

  bool get _isEditing => widget.initial != null;

  @override
  void initState() {
    super.initState();
    // Pre-fill with the existing values when editing.
    final topic = widget.initial;
    _nameController = TextEditingController(text: topic?.name ?? '');
    _noteController = TextEditingController(text: topic?.note ?? '');
    _minutesController = TextEditingController(
      text: topic == null ? '' : '${topic.estimatedMinutes}',
    );
    // A new topic starts unrated: no default rating is chosen for the
    // student.
    _confidence = topic?.confidence;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _noteController.dispose();
    _minutesController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final outcome = await ref
        .read(topicFormViewModelProvider(widget.examId).notifier)
        .save(
          topicId: widget.initial?.id,
          input: TopicInput(
            name: _nameController.text,
            note: _noteController.text,
            confidence: _confidence,
            estimatedMinutes: int.parse(_minutesController.text.trim()),
          ),
        );
    if (outcome == null || !mounted) return;

    final String message;
    if (outcome.queuedOffline) {
      message = 'Saved on this phone. It will sync when you\'re back online.';
    } else {
      message = _isEditing ? 'Topic updated.' : 'Topic saved.';
    }
    showTendraSnackBar(context, message);
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final status = ref.watch(topicFormViewModelProvider(widget.examId));
    final subject = widget.exam?.subject ?? 'Topic';

    return Scaffold(
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              ScreenHeader(
                // The subject comes from the parent exam (no free-text
                // subject field on topics).
                eyebrow: subject,
                title: 'Topic details',
                onBack: () => context.pop(),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LabeledField(
                      label: 'Topic name',
                      child: TextFormField(
                        controller: _nameController,
                        textCapitalization: TextCapitalization.sentences,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          hintText: 'Cell Division',
                        ),
                        validator: (value) => Validators.requiredText(
                          value,
                          fieldName: 'a topic name',
                          maxLength: Validators.nameMaxLength,
                        ),
                      ),
                    ),
                    LabeledField(
                      label: 'What needs attention?',
                      child: TextFormField(
                        controller: _noteController,
                        textCapitalization: TextCapitalization.sentences,
                        minLines: 2,
                        maxLines: 4,
                        decoration: const InputDecoration(
                          hintText:
                              'Mitosis, meiosis, and chromosome behavior '
                              '(optional)',
                        ),
                        validator: (value) => Validators.optionalText(
                          value,
                          maxLength: Validators.noteMaxLength,
                        ),
                      ),
                    ),
                    LabeledField(
                      label: 'Current confidence (optional)',
                      child: _ConfidencePicker(
                        value: _confidence,
                        onChanged: status.isSubmitting
                            ? null
                            : (value) => setState(() => _confidence = value),
                      ),
                    ),
                    LabeledField(
                      label: 'Estimated study time',
                      child: TextFormField(
                        controller: _minutesController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _submit(),
                        decoration: const InputDecoration(
                          hintText: '150',
                          suffixText: 'minutes',
                        ),
                        validator: Validators.estimatedMinutes,
                      ),
                    ),
                    const SizedBox(height: 4),
                    if (status.errorMessage != null)
                      FormErrorMessage(message: status.errorMessage!),
                    TendraPrimaryButton(
                      label: _isEditing ? 'Save changes' : 'Save topic',
                      onPressed: _submit,
                      isLoading: status.isSubmitting,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Low / Medium / High pills (Figma S16). Information only: it does not
/// change scheduling.
///
/// Optional (DEC-001 M12): nothing is selected for a new topic, and tapping
/// the selected pill again clears it back to "Not rated". The helper line
/// below the pills is a proposed extension of S16 (not in Figma).
class _ConfidencePicker extends StatelessWidget {
  const _ConfidencePicker({required this.value, required this.onChanged});

  /// Null means "Not rated".
  final TopicConfidence? value;
  final ValueChanged<TopicConfidence?>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: _pills()),
        const SizedBox(height: 6),
        Text(
          value == null
              ? 'Not rated. Rate it whenever you like.'
              : 'Tap ${value!.label} again to clear your rating.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }

  List<Widget> _pills() {
    return [
      for (final option in TopicConfidence.values) ...[
        if (option != TopicConfidence.values.first) const SizedBox(width: 8),
        Expanded(
          child: Semantics(
            button: true,
            selected: option == value,
            child: Material(
              color: option == value
                  ? TendraColors.forest
                  : TendraColors.mint,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(
                  color: option == value
                      ? TendraColors.forest
                      : TendraColors.line,
                ),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                // Tapping the selected option again clears the rating.
                onTap: onChanged == null
                    ? null
                    : () => onChanged!(option == value ? null : option),
                child: SizedBox(
                  height: 46,
                  child: Center(
                    child: Text(
                      option.label,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: option == value
                            ? TendraColors.surface
                            : TendraColors.forest,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ];
  }
}

/// Shown when the topic to edit can't be found.
class _TopicMissing extends StatelessWidget {
  const _TopicMissing({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            ScreenHeader(
              eyebrow: 'Topic',
              title: 'Topic details',
              onBack: () => context.pop(),
            ),
            EmptyState(
              icon: Icons.search_off,
              title: 'Topic not found',
              message: message,
            ),
          ],
        ),
      ),
    );
  }
}
