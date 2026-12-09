import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';
import 'package:tendra/ui/core/themes/tendra_tokens.dart';
import 'package:tendra/ui/core/ui/form_widgets.dart';
import 'package:tendra/ui/core/ui/tendra_button.dart';
import 'package:tendra/ui/core/ui/tendra_status_mark.dart';
import 'package:tendra/ui/plan/view_models/schedule_view_model.dart';
import 'package:tendra/ui/plan/widgets/schedule_widgets.dart';
import 'package:tendra/ui/session/view_models/confirm_passed_view_model.dart';

/// Missed sessions (MVP step 9, M16): screens and parts for confirming
/// planned sessions whose time passed without the timer.

/// The confirm form inside a session's details sheet.
///
///   What happened?   (Missed) (Partly done) (Done)
///   FOCUSED MINUTES  [-]  30 minutes  [+]
///   Planned: 30 minutes. Change it to the time you actually focused.
///   [ Save as done, 30 minutes ]
///
/// The planned length is only a suggestion. The number is part of the save
/// button, so the student confirms it before anything is credited.
class PassedConfirmForm extends ConsumerStatefulWidget {
  const PassedConfirmForm({
    super.key,
    required this.item,
    required this.onSaved,
  });

  final ScheduleItem item;
  final VoidCallback onSaved;

  @override
  ConsumerState<PassedConfirmForm> createState() => _PassedConfirmFormState();
}

class _PassedConfirmFormState extends ConsumerState<PassedConfirmForm> {
  static const _step = 5;
  PassedOutcome? _outcome;
  late int _minutes = widget.item.session.plannedMinutes;

  void _change(int by) => setState(
    () =>
        _minutes = (_minutes + by).clamp(1, ConfirmPassedViewModel.maxMinutes),
  );

  Future<void> _save() async {
    final outcome = _outcome;
    if (outcome == null) return;
    final saved = await ref
        .read(confirmPassedViewModelProvider.notifier)
        .confirm(
          widget.item.session.id,
          outcome: outcome,
          focusedMinutes: _minutes,
        );
    if (saved && mounted) widget.onSaved();
  }

  String get _saveLabel {
    final minutes = '$_minutes ${_minutes == 1 ? 'minute' : 'minutes'}';
    return switch (_outcome) {
      PassedOutcome.missed => 'Save as missed',
      PassedOutcome.partlyDone => 'Save as partly done, $minutes',
      PassedOutcome.done || null => 'Save as done, $minutes',
    };
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(confirmPassedViewModelProvider);
    final busy = state.isWorking;
    final error = state.errorMessage;
    final outcome = _outcome;
    final planned = widget.item.session.plannedMinutes;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'The planned time passed and the timer was not used. What '
          'happened?',
          style: TendraText.body,
        ),
        const SizedBox(height: TendraSpace.s12),
        Wrap(
          spacing: TendraSpace.s8,
          runSpacing: TendraSpace.s8,
          children: [
            for (final (choice, label) in const [
              (PassedOutcome.missed, 'Missed'),
              (PassedOutcome.partlyDone, 'Partly done'),
              (PassedOutcome.done, 'Done'),
            ])
              ChoiceChip(
                label: Text(label),
                selected: outcome == choice,
                onSelected: busy
                    ? null
                    : (_) => setState(() => _outcome = choice),
              ),
          ],
        ),
        if (outcome != null && outcome.needsMinutes) ...[
          const SizedBox(height: TendraSpace.s16),
          const Text('FOCUSED MINUTES', style: TendraText.overline),
          Row(
            children: [
              IconButton(
                tooltip: 'Five minutes less',
                onPressed: busy || _minutes <= 1 ? null : () => _change(-_step),
                icon: const Icon(Icons.remove),
              ),
              Expanded(
                child: Text(
                  '$_minutes ${_minutes == 1 ? 'minute' : 'minutes'}',
                  textAlign: TextAlign.center,
                  style: TendraText.titleS,
                ),
              ),
              IconButton(
                tooltip: 'Five minutes more',
                onPressed: busy || _minutes >= ConfirmPassedViewModel.maxMinutes
                    ? null
                    : () => _change(_step),
                icon: const Icon(Icons.add),
              ),
            ],
          ),
          Text(
            'Planned: $planned minutes. Change it to the time you actually '
            'focused. Only these minutes count.',
            style: TendraText.caption,
          ),
        ],
        if (outcome == PassedOutcome.missed) ...[
          const SizedBox(height: TendraSpace.s12),
          Text(
            'The work stays with ${widget.item.topicName}, so your next '
            'plan includes it.',
            style: TendraText.caption,
          ),
        ],
        const SizedBox(height: TendraSpace.s16),
        if (error != null) FormErrorMessage(message: error),
        if (outcome == null)
          const Text('Choose what happened.', style: TendraText.caption)
        else
          TendraPrimaryButton(
            label: _saveLabel,
            isLoading: busy,
            onPressed: _save,
          ),
      ],
    );
  }
}

/// Home: "N sessions need you", shown only when a planned session's time
/// passed without the timer. A box, because the student acts on it.
class NeedsYouPanel extends ConsumerWidget {
  const NeedsYouPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final passed = ref.watch(scheduleProvider).needingConfirmation;
    if (passed.isEmpty) return const SizedBox.shrink();
    final count = passed.length;

    return Padding(
      padding: const EdgeInsets.only(bottom: TendraSpace.s24),
      child: Container(
        padding: const EdgeInsets.all(TendraSpace.s16),
        decoration: BoxDecoration(
          color: TendraColors.mint,
          borderRadius: BorderRadius.circular(TendraRadius.card),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const TendraStatusMark(TendraStatus.needsConfirmation),
                const SizedBox(width: TendraSpace.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        count == 1
                            ? '1 session needs you'
                            : '$count sessions need you',
                        style: TendraText.titleS,
                      ),
                      const SizedBox(height: TendraSpace.s4),
                      Text(
                        count == 1
                            ? 'Its planned time passed without the timer. '
                                  'Confirm what happened.'
                            : 'Their planned time passed without the timer. '
                                  'Confirm what happened to each.',
                        style: TendraText.bodyS,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: TendraSpace.s12),
            TendraSecondaryButton(
              label: 'Confirm what happened',
              onPressed: () => count == 1
                  ? showSessionDetails(context, passed.single)
                  : showPassedSessions(context),
            ),
          ],
        ),
      ),
    );
  }
}

/// The list of sessions that need confirming, with the quiet "Mark all as
/// missed". Closes itself once nothing is left to confirm.
Future<void> showPassedSessions(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => const SafeArea(child: _PassedSessionsSheet()),
  );
}

class _PassedSessionsSheet extends ConsumerStatefulWidget {
  const _PassedSessionsSheet();

  @override
  ConsumerState<_PassedSessionsSheet> createState() =>
      _PassedSessionsSheetState();
}

class _PassedSessionsSheetState extends ConsumerState<_PassedSessionsSheet> {
  bool _closing = false;

  Future<void> _markAllMissed(List<ScheduleItem> passed) async {
    final count = passed.length;
    final sure = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: TendraColors.surface,
        title: Text(
          'Mark $count sessions as missed?',
          style: TendraText.section,
        ),
        content: const Text(
          'They stay in your history as missed, and no minutes are counted. '
          'Their work stays with each topic for your next plan.',
          style: TendraText.body,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Mark as missed'),
          ),
        ],
      ),
    );
    if (!(sure ?? false)) return;
    await ref.read(confirmPassedViewModelProvider.notifier).markAllMissed([
      for (final item in passed) item.session.id,
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final passed = ref.watch(scheduleProvider).needingConfirmation;
    final state = ref.watch(confirmPassedViewModelProvider);
    final error = state.errorMessage;

    if (passed.isEmpty && !_closing) {
      _closing = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).pop();
      });
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        TendraSpace.page,
        0,
        TendraSpace.page,
        TendraSpace.s24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('NEEDS YOU', style: TendraText.overline),
          const SizedBox(height: TendraSpace.s8),
          Semantics(
            header: true,
            child: const Text(
              'Confirm what happened',
              style: TendraText.section,
            ),
          ),
          const SizedBox(height: TendraSpace.s4),
          const Text(
            'Tap a session to say if it was missed, partly done or done.',
            style: TendraText.bodyS,
          ),
          const SizedBox(height: TendraSpace.s16),
          for (final item in passed) ScheduleSessionRow(item: item),
          if (error != null) FormErrorMessage(message: error),
          if (passed.length >= 2)
            Center(
              child: TendraQuietButton(
                label: 'Mark all ${passed.length} as missed',
                onPressed: state.isWorking
                    ? null
                    : () => _markAllMissed(passed),
              ),
            ),
        ],
      ),
    );
  }
}
