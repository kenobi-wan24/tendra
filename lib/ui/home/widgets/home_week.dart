import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:tendra/routing/routes.dart';
import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';
import 'package:tendra/ui/core/themes/tendra_tokens.dart';
import 'package:tendra/ui/core/ui/date_day.dart';
import 'package:tendra/ui/home/view_models/home_view_model.dart';

/// "THIS WEEK": Monday to Sunday with today outlined.
///
/// No study plan exists yet, so no day shows planned or finished study, and
/// a sentence says so. Nothing is filled in until real sessions exist.
class HomeWeek extends StatelessWidget {
  const HomeWeek({super.key, required this.state});

  final HomeUiState state;

  @override
  Widget build(BuildContext context) {
    final today = state.today;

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
                  const Text('THIS WEEK', style: TendraText.overline),
                  const SizedBox(height: TendraSpace.s4),
                  Semantics(
                    header: true,
                    child: const Text('Your week', style: TendraText.section),
                  ),
                ],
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
        const SizedBox(height: TendraSpace.s12),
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
                    hasStudy: false,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: TendraSpace.s8),
        const Text(
          'Your week fills in once you generate a study plan.',
          style: TendraText.caption,
        ),
      ],
    );
  }
}
