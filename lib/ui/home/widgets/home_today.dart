import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tendra/routing/routes.dart';
import 'package:tendra/ui/availability/widgets/availability_format.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';
import 'package:tendra/ui/core/themes/tendra_tokens.dart';
import 'package:tendra/ui/home/view_models/home_view_model.dart';
import 'package:tendra/ui/plan/view_models/schedule_view_model.dart';
import 'package:tendra/ui/plan/widgets/schedule_widgets.dart';

/// Today's focus (HOME-01): shown once a plan with upcoming sessions exists,
/// in place of "Your next step".
///
///   TODAY'S FOCUS
///   3 sessions today, 1 h 30 min
///   4:00 PM  (o)  [ Cells                        ]   ← up next, mint panel
///                 [ For Biology Exam             ]
///                 [ ( Begin focus session )      ]
///   4:30 PM  (o)  Genetics ...
///
/// With nothing left today it shows the next session and its day.
class HomeToday extends ConsumerWidget {
  const HomeToday({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final schedule = ref.watch(scheduleProvider);
    final upNext = schedule.upNext;
    if (upNext == null) return const SizedBox.shrink();

    final today = schedule.on(schedule.today);
    final hasToday = today.isNotEmpty;
    final todayMinutes = today.fold(
      0,
      (sum, item) => sum + item.session.plannedMinutes,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    hasToday ? 'TODAY\'S FOCUS' : 'UP NEXT',
                    style: TendraText.overline,
                  ),
                  const SizedBox(height: TendraSpace.s4),
                  Semantics(
                    header: true,
                    child: Text(
                      hasToday
                          ? '${today.length} '
                                '${today.length == 1 ? 'session' : 'sessions'} '
                                'today'
                          : 'Nothing planned today',
                      style: TendraText.section,
                    ),
                  ),
                ],
              ),
            ),
            ScheduleLink(
              label: 'New plan',
              onTap: () => context.push(Routes.generatePlan),
            ),
          ],
        ),
        const SizedBox(height: TendraSpace.s4),
        Text(
          hasToday
              ? '${formatStudyTime(todayMinutes)} of study planned for today.'
              : 'Your next session is on '
                    '${formatLongDate(upNext.session.plannedStart)}.',
          style: TendraText.bodyS,
        ),
        const SizedBox(height: TendraSpace.s16),
        if (hasToday)
          for (final item in today)
            ScheduleSessionRow(
              item: item,
              isUpNext: item.session.id == upNext.session.id,
            )
        else
          ScheduleSessionRow(item: upNext, isUpNext: true),
      ],
    );
  }
}
