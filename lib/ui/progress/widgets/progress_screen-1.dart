import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:tendra/routing/routes.dart';
import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';
import 'package:tendra/ui/core/themes/tendra_tokens.dart';
import 'package:tendra/ui/core/ui/tendra_button.dart';
import 'package:tendra/ui/core/ui/tendra_page_header.dart';
import 'package:tendra/ui/home/view_models/home_view_model.dart';
import 'package:tendra/ui/plan/widgets/schedule_widgets.dart';
import 'package:tendra/ui/progress/view_models/progress_view_model.dart';
import 'package:tendra/ui/progress/widgets/progress_widgets.dart';

/// Progress tab (PRG-01 Overview, PRG-04 History, PRG-06 empty history),
/// in the Growing Notebook style (Figma "Visual Redesign – Iteration 2",
/// 05 · Progress).
///
/// Four separate measures, never mixed:
/// - Preparation: "X% prepared" from confirmed focused minutes (H9).
/// - Focused time this week.
/// - Topic confidence: the student's own rating, information only.
/// - Leaves (M23): never part of preparation.
///
/// History lists sessions that happened or are waiting for confirmation.
/// Upcoming sessions and sessions replaced by a newer plan are left out
/// (owner decision, 9 Dec 2026).
class ProgressScreen extends ConsumerWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(progressProvider);
    final showHistory = ref.watch(progressShowHistoryProvider);

    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          TendraSpace.page,
          TendraSpace.s16,
          TendraSpace.page,
          TendraSpace.s32,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const TendraPageHeader(
              overline: 'YOUR GROWTH',
              title: 'Your',
              titleAccent: 'progress',
              subtitle:
                  'None of these is a grade, and none of them changes your '
                  'plan.',
            ),
            const SizedBox(height: TendraSpace.s16),
            ProgressTabs(
              showHistory: showHistory,
              onChanged: ref
                  .read(progressShowHistoryProvider.notifier)
                  .showHistory,
            ),
            const SizedBox(height: TendraSpace.s24),
            if (data.isLoading)
              const Padding(
                padding: EdgeInsets.only(top: TendraSpace.s48),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (showHistory)
              _History(data: data)
            else
              _Overview(data: data),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// PRG-01: Overview

class _Overview extends StatelessWidget {
  const _Overview({required this.data});

  final ProgressData data;

  @override
  Widget build(BuildContext context) {
    if (data.exams.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Nothing to track yet', style: TendraText.section),
          const SizedBox(height: TendraSpace.s8),
          const Text(
            'Add an exam with its topics. Your preparation and study time '
            'show here once you start studying.',
            style: TendraText.body,
          ),
          const SizedBox(height: TendraSpace.s24),
          TendraPrimaryButton(
            label: 'Add an exam',
            onPressed: () => context.push(Routes.newExam),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ProgressSectionTitle(
          title: 'Preparation',
          caption:
              'Minutes you studied compared with the minutes you estimated. '
              'It isn\'t a mastery score.',
        ),
        for (final exam in data.exams) ...[
          const SizedBox(height: TendraSpace.s16),
          ExamPrepRow(exam: exam),
          for (final topic in exam.topics) TopicProgressLine(topic: topic),
        ],
        const ProgressDivider(),
        const ProgressSectionTitle(
          title: 'Focused time',
          caption: 'Minutes you confirmed after studying.',
        ),
        const SizedBox(height: TendraSpace.s16),
        FocusedWeek(data: data),
        if (data.allTopics.isNotEmpty) ...[
          const ProgressDivider(),
          const ProgressSectionTitle(
            title: 'Topic confidence',
            caption:
                'Your own rating after studying. It never changes your plan '
                'or your preparation.',
          ),
          const SizedBox(height: TendraSpace.s12),
          ConfidenceList(topics: data.allTopics),
        ],
        const ProgressDivider(),
        const ProgressSectionTitle(
          title: 'Leaves',
          caption:
              'Finish a session, grow a leaf. Leaves never change your '
              'preparation.',
        ),
        const SizedBox(height: TendraSpace.s12),
        LeavesSummary(exams: data.exams),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// PRG-04 / PRG-06: History

class _History extends StatelessWidget {
  const _History({required this.data});

  final ProgressData data;

  @override
  Widget build(BuildContext context) {
    final minutes = data.weekMinutes;
    final sessions = data.weekSessions;
    final weekLine = minutes == 0
        ? 'No study time confirmed this week yet.'
        : '${formatStudyTime(minutes)} in $sessions '
              '${sessions == 1 ? 'session' : 'sessions'}.';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: const Text('This week', style: TendraText.section),
        ),
        const SizedBox(height: TendraSpace.s4),
        Text(weekLine, style: TendraText.body),
        if (!data.hasHistory) ...[
          const SizedBox(height: TendraSpace.s32),
          const Text('No study history yet', style: TendraText.titleS),
          const SizedBox(height: TendraSpace.s4),
          const Text(
            'Sessions show here after their time passes, as done, partly '
            'done, missed or interrupted.',
            style: TendraText.body,
          ),
        ] else
          for (final day in data.history) ...[
            const SizedBox(height: TendraSpace.s24),
            Semantics(
              header: true,
              child: Text(
                _dayTitle(day.day, data.today),
                style: TendraText.label.copyWith(color: TendraColors.muted),
              ),
            ),
            const SizedBox(height: TendraSpace.s4),
            for (final item in day.items) ScheduleSessionRow(item: item),
          ],
      ],
    );
  }

  static String _dayTitle(DateTime day, DateTime today) {
    final date = DateFormat('EEEE, d MMMM').format(day);
    final diff = today.difference(day).inDays;
    if (diff == 0) return 'Today, $date';
    if (diff == 1) return 'Yesterday, $date';
    return date;
  }
}
