import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:tendra/domain/models/study_session.dart';
import 'package:tendra/ui/availability/widgets/availability_format.dart';
import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';
import 'package:tendra/ui/core/themes/tendra_tokens.dart';
import 'package:tendra/ui/core/ui/focus_ring.dart';
import 'package:tendra/ui/core/ui/notebook_card.dart';
import 'package:tendra/ui/core/ui/on_dark_buttons.dart';
import 'package:tendra/ui/home/view_models/home_view_model.dart';
import 'package:tendra/ui/plan/view_models/schedule_view_model.dart';
import 'package:tendra/ui/plan/widgets/schedule_widgets.dart';

/// Today's focus (HOME-01), redesigned 10 Dec 2026 (owner request).
///
///   ┌──────────────────────────────(ring)┐   forest card, Home's one
///   │ Up next at 4:00 PM                 │   primary action
///   │ Cell Division                      │
///   │ For Biology Unit Test. 30 minutes. │
///   │ [ ▶ Begin focus session          ] │
///   │ 40 of 120 min studied today.       │
///   └────────────────────────────────────╯
///   LATER TODAY
///   4:35 PM  Genetics ...                    hairline rows
///
/// The ring is real data: minutes studied today out of minutes planned
/// today. The sentence under the button says the same in words.
class HomeToday extends ConsumerWidget {
  const HomeToday({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final schedule = ref.watch(scheduleProvider);
    final upNext = schedule.upNext;
    if (upNext == null) return const SizedBox.shrink();

    final today = schedule.on(schedule.today);
    final later = [
      for (final item in today)
        if (item.session.id != upNext.session.id &&
            item.session.isUpcoming(schedule.now))
          item,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _UpNextCard(item: upNext, today: today, schedule: schedule),
        if (later.isNotEmpty) ...[
          const SizedBox(height: TendraSpace.s24),
          const Text('LATER TODAY', style: TendraText.overline),
          const SizedBox(height: TendraSpace.s8),
          for (final item in later) ScheduleSessionRow(item: item),
        ],
      ],
    );
  }
}

class _UpNextCard extends StatelessWidget {
  const _UpNextCard({
    required this.item,
    required this.today,
    required this.schedule,
  });

  final ScheduleItem item;
  final List<ScheduleItem> today;
  final ScheduleData schedule;

  @override
  Widget build(BuildContext context) {
    final session = item.session;
    final isToday = item.day == schedule.today;

    final String when;
    if (item.canContinue) {
      when = 'In progress';
    } else if (isToday) {
      when = 'Up next at ${sessionTime(item)}';
    } else {
      when = 'Up next on ${formatLongDate(session.plannedStart)}';
    }

    final planned = today.fold(0, (sum, i) => sum + i.session.plannedMinutes);
    final studied = today.fold(0, (sum, i) {
      final s = i.session;
      final counts =
          s.status == SessionStatus.completed ||
          s.status == SessionStatus.partial;
      return sum + (counts ? (s.focusedMinutes ?? 0) : 0);
    });
    final showRing = isToday && planned > 0;

    final String label;
    final VoidCallback? onPressed;
    if (item.canContinue) {
      label = 'Continue session';
      onPressed = () => beginFocusSession(context, item);
    } else if (item.canStart) {
      label = 'Begin focus session';
      onPressed = () => beginFocusSession(context, item);
    } else {
      // A disabled button says why: future sessions start on their day.
      label = 'Starts ${DateFormat('EEEE').format(session.plannedStart)}';
      onPressed = null;
    }

    return NotebookCard(
      tone: NotebookCardTone.forest,
      padding: EdgeInsets.zero,
      child: Stack(
        children: [
          if (showRing)
            Positioned(
              top: -22,
              right: -22,
              child: ExcludeSemantics(
                child: FocusRing(
                  progress: studied / planned,
                  size: 104,
                  stroke: 12,
                  showHead: false,
                ),
              ),
            ),
          InkWell(
            onTap: () => showSessionDetails(context, item),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                TendraSpace.s16,
                TendraSpace.s16,
                TendraSpace.s16,
                TendraSpace.s16,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    // Keep the words clear of the ring.
                    padding: EdgeInsets.only(right: showRing ? 72 : 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          when,
                          style: TendraText.label.copyWith(
                            color: TendraColors.onDarkMuted,
                          ),
                        ),
                        const SizedBox(height: TendraSpace.s8),
                        Semantics(
                          header: true,
                          child: Text(
                            item.topicName,
                            style: TendraText.section.copyWith(
                              color: TendraColors.onDark,
                              fontSize: 28,
                              height: 34 / 28,
                            ),
                          ),
                        ),
                        const SizedBox(height: TendraSpace.s4),
                        Text(
                          'For ${item.examTitle}. '
                          '${session.plannedMinutes} minutes.',
                          style: TendraText.bodyS.copyWith(
                            color: TendraColors.onDarkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: TendraSpace.s16),
                  TendraLightButton(
                    label: label,
                    icon: onPressed == null ? null : Icons.play_arrow_rounded,
                    onPressed: onPressed,
                  ),
                  if (showRing) ...[
                    const SizedBox(height: TendraSpace.s12),
                    Text(
                      '${formatStudyTime(studied)} of '
                      '${formatStudyTime(planned)} studied today.',
                      style: TendraText.caption.copyWith(
                        color: TendraColors.onDarkMuted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
