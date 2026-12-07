import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:tendra/domain/models/exam.dart';
import 'package:tendra/domain/validation/validators.dart';
import 'package:tendra/routing/routes.dart';
import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/ui/form_widgets.dart';
import 'package:tendra/ui/core/ui/info_note.dart';
import 'package:tendra/ui/core/ui/screen_header.dart';
import 'package:tendra/ui/core/ui/tendra_button.dart';
import 'package:tendra/ui/exams/view_models/exam_form_view_model.dart';
import 'package:tendra/utils/clock.dart';

/// Add Exam form (Figma S14), minimal version.
///
/// Left out for now: "Target grade" (not in the approved requirements) and
/// the optional exam time (design-pending). Editing an exam comes later.
class ExamFormScreen extends ConsumerStatefulWidget {
  const ExamFormScreen({super.key});

  @override
  ConsumerState<ExamFormScreen> createState() => _ExamFormScreenState();
}

class _ExamFormScreenState extends ConsumerState<ExamFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _subjectController = TextEditingController();
  final _notesController = TextEditingController();
  final _dateController = TextEditingController();
  DateTime? _examDate;

  @override
  void dispose() {
    _titleController.dispose();
    _subjectController.dispose();
    _notesController.dispose();
    _dateController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final today = ref.read(clockProvider)();
    final picked = await showDatePicker(
      context: context,
      initialDate: _examDate ?? today.add(const Duration(days: 7)),
      firstDate: DateTime(today.year, today.month, today.day),
      lastDate: DateTime(today.year + 3),
      helpText: 'Exam date',
    );
    if (picked == null) return;
    setState(() {
      _examDate = picked;
      _dateController.text = DateFormat('MMM d, y').format(picked);
    });
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final outcome = await ref
        .read(examFormViewModelProvider.notifier)
        .save(
          ExamInput(
            title: _titleController.text,
            subject: _subjectController.text,
            examDate: _examDate!,
            notes: _notesController.text,
          ),
        );
    if (outcome == null || !mounted) return;

    showTendraSnackBar(
      context,
      outcome.queuedOffline
          ? 'Exam saved on this phone. It will sync when you\'re back online.'
          : 'Exam saved. Now add its topics.',
    );
    // Next step in the main flow: add topics to the new exam.
    context.pushReplacement(Routes.examTopics(outcome.id));
  }

  @override
  Widget build(BuildContext context) {
    final status = ref.watch(examFormViewModelProvider);
    final today = ref.watch(clockProvider)();

    return Scaffold(
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              ScreenHeader(
                eyebrow: 'Add or edit',
                title: 'Exam details',
                onBack: () => context.pop(),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LabeledField(
                      label: 'Exam name',
                      child: TextFormField(
                        controller: _titleController,
                        textCapitalization: TextCapitalization.sentences,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          hintText: 'Biology Unit Test',
                        ),
                        validator: (value) => Validators.requiredText(
                          value,
                          fieldName: 'the exam name',
                          maxLength: Validators.nameMaxLength,
                        ),
                      ),
                    ),
                    LabeledField(
                      label: 'Subject',
                      child: TextFormField(
                        controller: _subjectController,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(hintText: 'Biology'),
                        validator: (value) => Validators.requiredText(
                          value,
                          fieldName: 'the subject',
                          maxLength: Validators.subjectMaxLength,
                        ),
                      ),
                    ),
                    LabeledField(
                      label: 'Date',
                      child: TextFormField(
                        controller: _dateController,
                        readOnly: true,
                        onTap: _pickDate,
                        decoration: const InputDecoration(
                          hintText: 'Choose a date',
                          suffixIcon: Icon(
                            Icons.calendar_today_outlined,
                            color: TendraColors.forest,
                            size: 20,
                          ),
                        ),
                        validator: (_) => Validators.examDate(_examDate, today),
                      ),
                    ),
                    LabeledField(
                      label: 'Notes (optional)',
                      child: TextFormField(
                        controller: _notesController,
                        textCapitalization: TextCapitalization.sentences,
                        minLines: 2,
                        maxLines: 4,
                        decoration: const InputDecoration(
                          hintText: 'Units 2-4. Focus on diagrams and cell processes.',
                        ),
                        validator: (value) => Validators.optionalText(
                          value,
                          maxLength: Validators.examNotesMaxLength,
                        ),
                      ),
                    ),
                    const InfoNote(
                      icon: Icons.spa_outlined,
                      text:
                          'TENDRA will adapt the schedule without changing '
                          'completed sessions.',
                    ),
                    const SizedBox(height: 20),
                    if (status.errorMessage != null)
                      FormErrorMessage(message: status.errorMessage!),
                    TendraPrimaryButton(
                      label: 'Save exam',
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
