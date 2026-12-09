import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:tendra/routing/routes.dart';
import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';
import 'package:tendra/ui/core/themes/tendra_tokens.dart';
import 'package:tendra/ui/core/ui/tendra_button.dart';
import 'package:tendra/ui/core/ui/tendra_status_mark.dart';
import 'package:tendra/ui/home/view_models/home_view_model.dart';
import 'package:tendra/ui/plan/view_models/schedule_view_model.dart';
import 'package:tendra/ui/plan/widgets/schedule_widgets.dart';
import 'package:tendra/ui/progress/view_models/progress_view_model.dart';
import 'package:tendra/ui/progress/widgets/progress_tree.dart';
import 'package:tendra/ui/progress/widgets/progress_widgets.dart';

/// Progress tab, simpler version (Figma "Progress Redesign Exploration",
/// P1 v2 and P2 v2, approved 9 Dec 2026).
///
/// Overview: one exam at a time. One big number ("X% prepared", H9), the
/// exam's tree and a plain topic list.
/// History: minutes studied this week, slim day bars, and past sessions
/// newest first. Upcoming and replaced sessions are left out.
/// Both tabs link to a guide that explains Tendra's words.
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
          TendraSpace.s24,
          TendraSpace.page,
          TendraSpace.s32,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: const Text('Progress', style: TendraText.headline),
            ),
            const SizedBox(height: TendraSpace.s8),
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
// Overview

class _Overview extends ConsumerWidget {
  const _Overview({required this.data});

  final ProgressData data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final exam = data.examFor(ref.watch(progressExamProvider));
    if (exam == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Nothing to track yet', style: TendraText.section),
          const SizedBox(height: TendraSpace.s8),
          const Text(
            'Add an exam with its topics. Your progress shows here once you '
            'start studying.',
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

    final percent = exam.preparedPercent;
    final when = examWhen(exam.item.daysLeft);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SummaryCard(
          children: [
            ExamSwitch(
              exams: data.exams,
              selected: exam,
              onChoose: ref.read(progressExamProvider.notifier).choose,
              onDark: true,
            ),
            BigFigure(
              onDark: true,
              value: percent == null ? '–' : '$percent%',
              unit: 'prepared',
              line: percent == null
                  ? 'Add topics with estimated minutes to see this. $when'
                  : '${formatStudyTime(exam.studiedMinutes)} of '
                        '${formatStudyTime(exam.estimatedMinutes)} studied. '
                        '$when',
            ),
            if (percent != null) ...[
              const SizedBox(height: TendraSpace.s12),
              _PreparedBar(fraction: percent / 100),
            ],
            const SizedBox(height: TendraSpace.s4),
            const GuideLink(onDark: true),
          ],
        ),
        if (exam.topics.isEmpty) ...[
          const SizedBox(height: TendraSpace.s16),
          const Text(
            'No topics yet. Each topic you add grows one branch.',
            style: TendraText.body,
          ),
        ] else ...[
          const SizedBox(height: TendraSpace.s24),
          ProgressTree(
            branches: [
              for (final t in exam.topics)
                TreeBranch(
                  name: t.topic.name,
                  percent: t.preparedPercent == null
                      ? '–'
                      : '${t.preparedPercent}%',
                  fraction: t.fraction,
                  leaves: t.leaves,
                  leavesToday: t.leavesToday,
                ),
            ],
          ),
          const SizedBox(height: TendraSpace.s24),
          for (final topic in exam.topics) _TopicLine(topic: topic),
        ],
      ],
    );
  }
}

/// The forest card around the exam summary (owner request, 10 Dec 2026).
/// One corner is rounder than the others so it reads as drawn by hand.
/// No shadow.
class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    // Material (not a Container) so the taps inside show their ripple.
    return Material(
      color: TendraColors.forest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(TendraRadius.chip),
          topRight: Radius.circular(TendraRadius.chip),
          bottomLeft: Radius.circular(TendraRadius.chip),
          bottomRight: Radius.circular(TendraRadius.sheet),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          TendraSpace.s16,
          TendraSpace.s12,
          TendraSpace.s16,
          TendraSpace.s8,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    );
  }
}

/// Slim sage bar for "X% prepared". Decorative: the number above says it.
class _PreparedBar extends StatelessWidget {
  const _PreparedBar({required this.fraction});

  final double fraction;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(3),
        child: SizedBox(
          height: 6,
          child: Stack(
            children: [
              const Positioned.fill(
                child: ColoredBox(color: TendraColors.onDarkTrack),
              ),
              FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: fraction.clamp(0.0, 1.0),
                heightFactor: 1,
                child: const ColoredBox(color: TendraColors.sage),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One topic: name, leaves and status in words, and its percentage.
class _TopicLine extends StatelessWidget {
  const _TopicLine({required this.topic});

  final TopicProgress topic;

  @override
  Widget build(BuildContext context) {
    final percent = topic.preparedPercent;
    final leaves = switch (topic.leaves) {
      0 => 'No leaves yet.',
      1 => '1 leaf.',
      _ => '${topic.leaves} leaves.',
    };
    final String state;
    if (topic.isComplete) {
      state = ' Marked complete.';
    } else if (topic.plannedSessions > 0) {
      state = topic.plannedSessions == 1
          ? ' 1 session planned.'
          : ' ${topic.plannedSessions} sessions planned.';
    } else {
      state = '';
    }
    final shown = percent == null ? '–' : '$percent%';

    return Semantics(
      container: true,
      label:
          '${topic.topic.name}. '
          '${percent == null ? 'No estimate.' : '$percent% prepared.'} '
          '$leaves$state',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: TendraColors.line)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    topic.topic.name,
                    style: TendraText.label.copyWith(
                      color: TendraColors.forest,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text('$leaves$state', style: TendraText.caption),
                ],
              ),
            ),
            const SizedBox(width: TendraSpace.s12),
            Text(shown, style: TendraText.section.copyWith(fontSize: 22)),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// History

class _History extends StatelessWidget {
  const _History({required this.data});

  final ProgressData data;

  @override
  Widget build(BuildContext context) {
    final sessions = data.weekSessions;
    final leaves = data.weekLeaves;
    final line =
        '$sessions ${sessions == 1 ? 'session' : 'sessions'} studied. '
        '$leaves ${leaves == 1 ? 'leaf' : 'leaves'} grown.';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'This week',
          style: TendraText.label.copyWith(color: TendraColors.muted),
        ),
        BigFigure(
          value: '${data.weekMinutes}',
          unit: 'min studied',
          line: line,
        ),
        const GuideLink(),
        const SizedBox(height: TendraSpace.s16),
        WeekBars(
          week: data.week,
          minutes: data.minutesByDay,
          today: data.today,
        ),
        const SizedBox(height: TendraSpace.s32),
        if (data.history.isEmpty) ...[
          const Text('No study history yet', style: TendraText.titleS),
          const SizedBox(height: TendraSpace.s4),
          const Text(
            'Sessions show here after their time passes.',
            style: TendraText.body,
          ),
        ] else
          for (final item in data.history)
            _SessionLine(item: item, today: data.today),
      ],
    );
  }
}

/// One past session: mark, topic, when, and its status in words.
class _SessionLine extends StatelessWidget {
  const _SessionLine({required this.item, required this.today});

  final ScheduleItem item;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final session = item.session;
    final when = historyWhen(session.plannedStart, today);
    final (String word, Color color) = switch (item.status) {
      TendraStatus.done => (
        'Done, ${session.focusedMinutes ?? 0} min',
        TendraColors.forest,
      ),
      TendraStatus.partlyDone => (
        'Partly done, ${session.focusedMinutes ?? 0} min',
        TendraColors.forest,
      ),
      TendraStatus.missed => ('Missed', TendraColors.bark),
      TendraStatus.needsConfirmation => ('Confirm', TendraColors.forest),
      TendraStatus.interrupted => ('Interrupted', TendraColors.bark),
      _ => (item.statusText, TendraColors.forest),
    };

    return Semantics(
      button: true,
      label: '${item.topicName}, ${item.examTitle}. $when. ${item.statusText}.',
      excludeSemantics: true,
      child: InkWell(
        onTap: () => showSessionDetails(context, item),
        child: Container(
          constraints: const BoxConstraints(minHeight: TendraSize.minTouch),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: TendraColors.line)),
          ),
          child: Row(
            children: [
              TendraStatusMark(item.status),
              const SizedBox(width: TendraSpace.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.topicName,
                      style: TendraText.label.copyWith(
                        color: TendraColors.forest,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(when, style: TendraText.caption),
                  ],
                ),
              ),
              const SizedBox(width: TendraSpace.s8),
              Text(
                word,
                style: TendraText.caption.copyWith(
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Today, 8:30 AM", "Yesterday, 4:00 PM", "Wed, 7:00 PM" (this past
/// week), else "3 Nov, 4:00 PM".
String historyWhen(DateTime start, DateTime today) {
  final time = DateFormat('h:mm a').format(start);
  final day = DateTime(start.year, start.month, start.day);
  final ago = today.difference(day).inDays;
  if (ago == 0) return 'Today, $time';
  if (ago == 1) return 'Yesterday, $time';
  if (ago > 1 && ago < 7) return '${DateFormat('EEE').format(start)}, $time';
  return '${DateFormat('d MMM').format(start)}, $time';
}
