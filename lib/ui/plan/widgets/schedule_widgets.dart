import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:tendra/domain/models/study_session.dart';
import 'package:tendra/routing/routes.dart';
import 'package:tendra/ui/availability/widgets/availability_format.dart';
import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';
import 'package:tendra/ui/core/themes/tendra_tokens.dart';
import 'package:tendra/ui/core/ui/form_widgets.dart';
import 'package:tendra/ui/core/ui/session_row.dart';
import 'package:tendra/ui/core/ui/tendra_button.dart';
import 'package:tendra/ui/core/ui/tendra_status_mark.dart';
import 'package:tendra/ui/plan/view_models/schedule_view_model.dart';
import 'package:tendra/ui/session/view_models/focus_session_view_model.dart';
import 'package:tendra/utils/clock.dart';

/// "4:00 PM" for a session start.
String sessionTime(ScheduleItem item) => formatClock(
  item.session.plannedStart.hour * 60 + item.session.plannedStart.minute,
);

/// "4:00 PM–4:30 PM".
String sessionTimeRange(ScheduleItem item) {
  final start =
      item.session.plannedStart.hour * 60 + item.session.plannedStart.minute;
  return '${formatClock(start)}–'
      '${formatClock(start + item.session.plannedMinutes)}';
}

/// Opens the focus timer for a session: to start it, or to continue one
/// that is already running (M8).
void beginFocusSession(BuildContext context, ScheduleItem item) =>
    context.push(Routes.focusSession(item.session.id));

/// A schedule session as a [SessionRow]. Tapping it opens its details. The
/// up-next session holds the screen's one primary button.
class ScheduleSessionRow extends StatelessWidget {
  const ScheduleSessionRow({
    super.key,
    required this.item,
    this.isUpNext = false,
  });

  final ScheduleItem item;
  final bool isUpNext;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => showSessionDetails(context, item),
      child: SessionRow(
        time: sessionTime(item),
        duration: '${item.session.plannedMinutes} min',
        topic: item.topicName,
        exam: item.examTitle,
        status: item.status,
        statusText: isUpNext && item.status == TendraStatus.planned
            ? 'Planned, up next'
            : item.statusText,
        isUpNext: isUpNext,
        // A disabled button says why: future sessions start on their day.
        startLabel: item.canContinue
            ? 'Continue session'
            : item.canStart
            ? 'Begin focus session'
            : 'Starts ${DateFormat('EEEE').format(item.session.plannedStart)}',
        onStart: isUpNext && (item.canStart || item.canContinue)
            ? () => beginFocusSession(context, item)
            : null,
      ),
    );
  }
}

/// Session details: what, for which exam, when, and its status in words.
Future<void> showSessionDetails(BuildContext context, ScheduleItem item) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          TendraSpace.page,
          0,
          TendraSpace.page,
          TendraSpace.s24,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('STUDY SESSION', style: TendraText.overline),
            const SizedBox(height: TendraSpace.s8),
            Semantics(
              header: true,
              child: Text(item.topicName, style: TendraText.section),
            ),
            const SizedBox(height: TendraSpace.s4),
            Text(
              'For ${item.examTitle}.',
              style: TendraText.bodyS.copyWith(color: TendraColors.muted),
            ),
            const SizedBox(height: TendraSpace.s16),
            _DetailLine(
              icon: Icons.calendar_today_outlined,
              text: formatLongDate(item.session.plannedStart),
            ),
            _DetailLine(
              icon: Icons.schedule,
              text:
                  '${sessionTimeRange(item)}, '
                  '${item.session.plannedMinutes} minutes.',
            ),
            Row(
              children: [
                TendraStatusMark(item.status),
                const SizedBox(width: TendraSpace.s12),
                Expanded(
                  child: Text(
                    item.statusText,
                    style: TendraText.label.copyWith(
                      color: item.status.wordColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: TendraSpace.s24),
            if (item.canStart || item.canContinue)
              TendraPrimaryButton(
                label: item.canContinue
                    ? 'Continue session'
                    : 'Begin focus session',
                icon: Icons.play_arrow_rounded,
                onPressed: () {
                  Navigator.of(sheetContext).pop();
                  beginFocusSession(context, item);
                },
              )
            else if (item.needsInterruptionConfirm)
              _InterruptionConfirm(
                item: item,
                onSaved: () => Navigator.of(sheetContext).pop(),
              )
            else
              Text(
                switch (item.status) {
                  TendraStatus.planned
                      when item.session.status == SessionStatus.planned =>
                    'You can begin this session on its day.',
                  TendraStatus.needsConfirmation =>
                    'Confirming what happened arrives with missed-session '
                        'checks.',
                  _ => 'This session is saved in your history.',
                },
                style: TendraText.caption,
              ),
          ],
        ),
      ),
    ),
  );
}

/// The app closed during this session (interrupted, M8). The student says
/// what happened and how many minutes they focused (O-1). The time
/// already on the timer is the starting guess, never more than planned.
class _InterruptionConfirm extends ConsumerStatefulWidget {
  const _InterruptionConfirm({required this.item, required this.onSaved});

  final ScheduleItem item;
  final VoidCallback onSaved;

  @override
  ConsumerState<_InterruptionConfirm> createState() =>
      _InterruptionConfirmState();
}

class _InterruptionConfirmState extends ConsumerState<_InterruptionConfirm> {
  static const _step = 5;
  static const _max = 600; // the limit in firestore.rules
  late int _minutes;

  @override
  void initState() {
    super.initState();
    final session = widget.item.session;
    final until = session.interruptedAt ?? ref.read(clockProvider)();
    final timed = session.focusedSecondsAt(until) ~/ 60;
    _minutes = timed.clamp(0, session.plannedMinutes);
  }

  void _change(int by) =>
      setState(() => _minutes = (_minutes + by).clamp(0, _max));

  Future<void> _save({required bool completed}) async {
    final saved = await ref
        .read(confirmInterruptionViewModelProvider.notifier)
        .confirm(
          widget.item.session.id,
          completed: completed,
          focusedMinutes: _minutes,
        );
    if (saved && mounted) widget.onSaved();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(confirmInterruptionViewModelProvider);
    final error = state.errorMessage;
    final busy = state.isWorking;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Tendra closed while this session was running. Say what '
          'happened and how long you focused. The interruption stays in '
          'your history.',
          style: TendraText.body,
        ),
        const SizedBox(height: TendraSpace.s16),
        const Text('FOCUSED MINUTES', style: TendraText.overline),
        Row(
          children: [
            IconButton(
              tooltip: 'Five minutes less',
              onPressed: busy || _minutes == 0 ? null : () => _change(-_step),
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
              onPressed: busy || _minutes >= _max
                  ? null
                  : () => _change(_step),
              icon: const Icon(Icons.add),
            ),
          ],
        ),
        const SizedBox(height: TendraSpace.s16),
        if (error != null) FormErrorMessage(message: error),
        TendraPrimaryButton(
          label: 'I finished it',
          isLoading: busy,
          onPressed: () => _save(completed: true),
        ),
        const SizedBox(height: TendraSpace.s12),
        TendraSecondaryButton(
          label: 'I did part of it',
          onPressed: busy ? null : () => _save(completed: false),
        ),
      ],
    );
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: TendraSpace.s12),
      child: Row(
        children: [
          Icon(icon, size: 20, color: TendraColors.forestLight),
          const SizedBox(width: TendraSpace.s12),
          Expanded(child: Text(text, style: TendraText.body)),
        ],
      ),
    );
  }
}

/// A small text link used under section headers, e.g. "Open your plan".
class ScheduleLink extends StatelessWidget {
  const ScheduleLink({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        foregroundColor: TendraColors.forest,
        minimumSize: const Size(TendraSize.minTouch, TendraSize.minTouch),
        textStyle: TendraText.label,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label),
          const SizedBox(width: TendraSpace.s4),
          const Icon(Icons.arrow_forward, size: 16),
        ],
      ),
    );
  }
}

/// Opens the Plan tab.
void openPlanTab(BuildContext context) => context.go(Routes.plan);
