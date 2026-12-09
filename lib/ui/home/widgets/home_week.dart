import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:tendra/routing/routes.dart';
import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';
import 'package:tendra/ui/core/themes/tendra_tokens.dart';
import 'package:tendra/ui/core/ui/date_day.dart';
import 'package:tendra/ui/core/ui/notebook_card.dart';
import 'package:tendra/ui/home/view_models/home_view_model.dart';
import 'package:tendra/ui/plan/view_models/schedule_view_model.dart';

/// "THIS WEEK": Monday to Sunday with today outlined, on a paper card
/// (redesign, 10 Dec 2026).
///
/// Days with sessions get a small bar; tapping a day opens it on the Plan
/// tab. Before a plan exists, a sentence says why the week is empty.
class HomeWeek extends ConsumerWidget {
  const HomeWeek({super.key, required this.state});

  final HomeUiState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = state.today;
    final schedule = ref.watch(scheduleProvider);
    final weekSessions = [for (final day in state.week) ...schedule.on(day)];

    void openDay(DateTime day) {
      ref.read(scheduleSelectionProvider.notifier).selectDay(day);
      context.go(Routes.plan);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: const Text('THIS WEEK', style: TendraText.overline),
              ),
            ),
            TextButton(
              onPressed: () => context.go(Routes.plan),
              style: TextButton.styleFrom(
                foregroundColor: TendraColors.forest,
                minimumSize: const Size(
                  TendraSize.minTouch,
                  TendraSize.minTouch,
                ),
                textStyle: TendraText.label,
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('View plan'),
                  SizedBox(width: TendraSpace.s4),
                  Icon(Icons.arrow_forward, size: 16),
                ],
              ),
            ),
          ],
        ),
        NotebookCard(
          padding: const EdgeInsets.fromLTRB(
            TendraSpace.s8,
            TendraSpace.s12,
            TendraSpace.s8,
            TendraSpace.s12,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  for (final day in state.week)
                    Expanded(
                      // Seven 48-wide days need 336 px; on narrower phones they
                      // shrink a little instead of overflowing.
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: DateDay(
                          weekday: DateFormat('E').format(day),
                          date: '${day.day}',
                          isToday: day == today,
                          hasStudy: schedule.on(day).isNotEmpty,
                          onTap: () => openDay(day),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: TendraSpace.s8),
              Text(
                weekSessions.isEmpty
                    ? (schedule.hasAnySessions
                          ? 'No sessions this week. Tap a day to see it.'
                          : 'Your week fills in once you generate a study plan.')
                    : '${weekSessions.length} '
                          '${weekSessions.length == 1 ? 'session' : 'sessions'} this '
                          'week. Tap a day to see it.',
                textAlign: TextAlign.center,
                style: TendraText.caption,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
