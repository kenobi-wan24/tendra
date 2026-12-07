import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:tendra/routing/routes.dart';
import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';
import 'package:tendra/ui/core/ui/empty_state.dart';
import 'package:tendra/ui/core/ui/screen_header.dart';
import 'package:tendra/ui/core/ui/tendra_button.dart';
import 'package:tendra/ui/core/ui/tendra_card.dart';
import 'package:tendra/ui/core/ui/tendra_wordmark.dart';
import 'package:tendra/ui/exams/view_models/exams_view_model.dart';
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
    final nextExam = state.nextExam;

    return SafeArea(
      bottom: false,
      child: ListView(
        // Bottom padding leaves room for the floating navigation bar.
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
        children: [
          Row(
            children: [
              const TendraWordmark(),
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
          Text(state.greetingLine, style: TendraText.display),
          const SizedBox(height: 32),
          if (state.isLoadingExams)
            const Padding(
              padding: EdgeInsets.only(top: 40),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (nextExam != null)
            _NextExamCard(item: nextExam)
          else
            EmptyState(
              icon: Icons.calendar_today_outlined,
              title: 'No exams yet',
              message:
                  'Add your first exam and its topics. Tendra will shape a '
                  'study plan around the time you have.',
              action: TendraPrimaryButton(
                label: 'Add an exam',
                icon: Icons.arrow_forward,
                onPressed: () => context.push(Routes.newExam),
              ),
            ),
        ],
      ),
    );
  }
}

/// Dark "NEXT EXAM" card (Figma S06). The "% of your plan complete" line is
/// added once study sessions exist.
class _NextExamCard extends StatelessWidget {
  const _NextExamCard({required this.item});

  final ExamListItem item;

  @override
  Widget build(BuildContext context) {
    final exam = item.exam;
    final days = item.daysLeft == 0
        ? 'today'
        : '${item.daysLeft} ${item.daysLeft == 1 ? 'day' : 'days'}';

    return TendraCard.hero(
      onTap: () => context.push(Routes.examTopics(exam.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'NEXT EXAM',
            style: TendraText.eyebrow.copyWith(color: TendraColors.sunlight),
          ),
          const SizedBox(height: 8),
          Text(
            exam.title,
            style: TendraText.title.copyWith(color: TendraColors.surface),
          ),
          const SizedBox(height: 6),
          Text(
            '${DateFormat('MMM d, y').format(exam.examDate)} · $days',
            style: const TextStyle(color: TendraColors.mint, fontSize: 13),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: () => context.push(Routes.examTopics(exam.id)),
            style: FilledButton.styleFrom(
              backgroundColor: TendraColors.sunlightSoft,
              foregroundColor: TendraColors.forest,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: const Icon(Icons.spa_outlined, size: 18),
            label: const Text(
              'View topics',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
