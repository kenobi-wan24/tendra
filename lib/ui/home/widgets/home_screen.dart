import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';
import 'package:tendra/ui/core/ui/empty_state.dart';
import 'package:tendra/ui/core/ui/screen_header.dart';
import 'package:tendra/ui/core/ui/tendra_button.dart';
import 'package:tendra/ui/home/view_models/home_view_model.dart';
import 'package:tendra/utils/not_ready.dart';

/// Home tab View (Figma: "Home").
///
/// A View only draws the UI state it gets from [HomeViewModel] and forwards
/// taps; it contains no business logic.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(homeViewModelProvider);

    return SafeArea(
      bottom: false,
      child: ListView(
        // Bottom padding leaves room for the floating navigation bar.
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
        children: [
          Row(
            children: [
              const Icon(Icons.eco, color: TendraColors.forest, size: 22),
              const SizedBox(width: 8),
              Text(
                'TENDRA',
                style: TendraText.eyebrow.copyWith(
                  color: TendraColors.forest,
                  fontSize: 14,
                  letterSpacing: 3,
                ),
              ),
              const Spacer(),
              CircleIconButton(
                icon: Icons.notifications_none,
                tooltip: 'Notifications',
                onPressed: () => showNotReadyYet(context, 'Notifications'),
              ),
            ],
          ),
          const SizedBox(height: 28),
          Text(state.dateLabel, style: TendraText.eyebrow),
          const SizedBox(height: 6),
          // The student's name is added once sign-in exists (Day 2).
          Text('${state.greeting}.', style: TendraText.display),
          const SizedBox(height: 32),
          EmptyState(
            icon: Icons.calendar_today_outlined,
            title: 'No exams yet',
            message: 'Add your first exam and its topics. Tendra will shape a '
                'study plan around the time you have.',
            action: TendraPrimaryButton(
              label: 'Add an exam',
              icon: Icons.arrow_forward,
              onPressed: () => showNotReadyYet(context, 'Adding exams'),
            ),
          ),
        ],
      ),
    );
  }
}
