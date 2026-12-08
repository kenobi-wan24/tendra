import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:tendra/routing/routes.dart';
import 'package:tendra/ui/availability/widgets/availability_format.dart';
import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';
import 'package:tendra/ui/core/themes/tendra_tokens.dart';
import 'package:tendra/ui/core/ui/session_row.dart';
import 'package:tendra/ui/core/ui/tendra_button.dart';
import 'package:tendra/ui/core/ui/tendra_status_mark.dart';
import 'package:tendra/ui/plan/view_models/schedule_view_model.dart';
import 'package:tendra/utils/not_ready.dart';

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

/// Begins a focus session. The timer is the next module (Feature Group 7);
/// until it exists this says so instead of pretending.
void beginFocusSession(BuildContext context, ScheduleItem item) =>
    showNotReadyYet(context, 'The focus timer');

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
        startLabel: item.canStart
            ? 'Begin focus session'
            : 'Starts ${DateFormat('EEEE').format(item.session.plannedStart)}',
        onStart: isUpNext && item.canStart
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
            if (item.canStart)
              TendraPrimaryButton(
                label: 'Begin focus session',
                icon: Icons.play_arrow_rounded,
                onPressed: () {
                  Navigator.of(sheetContext).pop();
                  beginFocusSession(context, item);
                },
              )
            else
              Text(
                item.status == TendraStatus.planned
                    ? 'You can begin this session on its day.'
                    : 'Confirming what happened arrives with missed-session '
                          'checks.',
                style: TendraText.caption,
              ),
          ],
        ),
      ),
    ),
  );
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
