import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:tendra/domain/models/topic.dart';
import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';
import 'package:tendra/ui/core/themes/tendra_tokens.dart';
import 'package:tendra/ui/core/ui/exam_tree.dart';
import 'package:tendra/ui/core/ui/prep_branch.dart';
import 'package:tendra/ui/core/ui/tendra_status_mark.dart';
import 'package:tendra/ui/home/view_models/home_view_model.dart';
import 'package:tendra/ui/progress/view_models/progress_view_model.dart';

/// "Overview | History". Two options with words; the chosen one is filled
/// (the same control as the Plan tab's "Day | Week").
class ProgressTabs extends StatelessWidget {
  const ProgressTabs({
    super.key,
    required this.showHistory,
    required this.onChanged,
  });

  final bool showHistory;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<bool>(
      segments: const [
        ButtonSegment(value: false, label: Text('Overview')),
        ButtonSegment(value: true, label: Text('History')),
      ],
      selected: {showHistory},
      onSelectionChanged: (values) => onChanged(values.first),
      showSelectedIcon: false,
      style: SegmentedButton.styleFrom(
        selectedBackgroundColor: TendraColors.forest,
        selectedForegroundColor: TendraColors.onDark,
        foregroundColor: TendraColors.forest,
        backgroundColor: TendraColors.surface,
        side: const BorderSide(color: TendraColors.line),
        textStyle: TendraText.label,
        minimumSize: const Size(0, TendraSize.minTouch),
      ),
    );
  }
}

/// A section heading with the one sentence that says what it measures.
class ProgressSectionTitle extends StatelessWidget {
  const ProgressSectionTitle({
    super.key,
    required this.title,
    required this.caption,
  });

  final String title;
  final String caption;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(title, style: TendraText.section),
        ),
        const SizedBox(height: TendraSpace.s4),
        Text(caption, style: TendraText.bodyS),
      ],
    );
  }
}

/// The hairline between sections.
class ProgressDivider extends StatelessWidget {
  const ProgressDivider({super.key});

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(vertical: TendraSpace.s24),
    child: Divider(height: 1, color: TendraColors.line),
  );
}

/// "Exam in 8 days." / "Exam tomorrow." / "Exam today."
String examWhen(int daysLeft) => switch (daysLeft) {
  0 => 'Exam today.',
  1 => 'Exam tomorrow.',
  _ => 'Exam in $daysLeft days.',
};

/// One exam's preparation: "57% prepared", the prep branch, and a line
/// in words (PRG-01).
class ExamPrepRow extends StatelessWidget {
  const ExamPrepRow({super.key, required this.exam});

  final ExamProgress exam;

  @override
  Widget build(BuildContext context) {
    final percent = exam.preparedPercent;
    final topicCount = exam.topics.length;
    final topicsLine = topicCount == 1 ? '1 topic.' : '$topicCount topics.';
    final when = examWhen(exam.item.daysLeft);
    final label = percent == null
        ? '${exam.item.exam.title}. No topic estimates yet. $topicsLine $when'
        : '${exam.item.exam.title}. $percent% prepared. '
              '${exam.studiedMinutes} of ${exam.estimatedMinutes} minutes '
              'studied. $topicsLine $when';

    return Semantics(
      container: true,
      label: label,
      excludeSemantics: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 92,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  percent == null ? '–' : '$percent%',
                  style: TendraText.numeralL,
                ),
                Text('prepared', style: TendraText.caption),
              ],
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(exam.item.exam.title, style: TendraText.titleS),
                const SizedBox(height: TendraSpace.s8),
                if (exam.topics.isNotEmpty)
                  PrepBranch(
                    topics: [
                      for (final t in exam.topics)
                        PrepTopic(
                          studiedMinutes: t.studiedMinutes,
                          estimatedMinutes: t.topic.estimatedMinutes,
                        ),
                    ],
                  ),
                const SizedBox(height: TendraSpace.s8),
                Text(
                  percent == null
                      ? 'Add topics with estimated minutes to see this. $when'
                      : '${formatStudyTime(exam.studiedMinutes)} of '
                            '${formatStudyTime(exam.estimatedMinutes)} '
                            'studied. $topicsLine $when',
                  style: TendraText.caption,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One topic under its exam: minutes studied and left, and whether the
/// student marked it complete. Completion is never worked out from minutes.
class TopicProgressLine extends StatelessWidget {
  const TopicProgressLine({super.key, required this.topic});

  final TopicProgress topic;

  @override
  Widget build(BuildContext context) {
    final t = topic.topic;
    final minutes =
        '${topic.studiedMinutes} of ${t.estimatedMinutes} min studied.';
    final String state;
    if (topic.isComplete) {
      state = 'Marked complete.';
    } else if (topic.leftMinutes == 0) {
      state = 'Estimate reached. Not marked complete.';
    } else {
      state = '${topic.leftMinutes} min left.';
    }

    return Semantics(
      container: true,
      label: '${t.name}. $minutes $state',
      excludeSemantics: true,
      child: Container(
        margin: const EdgeInsets.only(left: 92),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: TendraColors.line)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.name,
                    style: TendraText.label.copyWith(
                      color: TendraColors.forest,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(minutes, style: TendraText.caption),
                ],
              ),
            ),
            const SizedBox(width: TendraSpace.s8),
            if (topic.isComplete) ...[
              const TendraStatusMark(TendraStatus.done, size: 16),
              const SizedBox(width: TendraSpace.s4),
              Text(
                'Complete',
                style: TendraText.caption.copyWith(
                  color: TendraColors.forest,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ] else
              Text(
                topic.leftMinutes == 0
                    ? 'Not marked complete'
                    : '${topic.leftMinutes} min left',
                style: TendraText.caption,
              ),
          ],
        ),
      ),
    );
  }
}

/// This week's focused time: the total, a bar per day and a sentence.
class FocusedWeek extends StatelessWidget {
  const FocusedWeek({super.key, required this.data});

  final ProgressData data;

  @override
  Widget build(BuildContext context) {
    final total = data.weekMinutes;
    final parts = <String>[
      for (final (i, day) in data.week.indexed)
        if (data.minutesByDay[i] > 0)
          '${data.minutesByDay[i]} min '
              '${day == data.today ? 'today' : DateFormat('EEEE').format(day)}',
    ];
    final sentence = parts.isEmpty
        ? 'No study time confirmed this week yet.'
        : '${_joinWords(parts)}.';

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
                    total == 0 ? '0 min' : formatStudyTime(total),
                    style: TendraText.numeralL,
                  ),
                  Text('this week', style: TendraText.caption),
                ],
              ),
            ),
            WeekBars(
              week: data.week,
              minutes: data.minutesByDay,
              today: data.today,
            ),
          ],
        ),
        const SizedBox(height: TendraSpace.s12),
        Text(sentence, style: TendraText.bodyS),
      ],
    );
  }
}

/// "60 min Monday, 30 min Tuesday and 30 min today".
String _joinWords(List<String> parts) {
  if (parts.length == 1) return parts.single;
  return '${parts.sublist(0, parts.length - 1).join(', ')} and ${parts.last}';
}

/// Seven small bars, Monday to Sunday, scaled to the week's longest day.
/// Decoration only: the sentence beside it says the same in words.
class WeekBars extends StatelessWidget {
  const WeekBars({
    super.key,
    required this.week,
    required this.minutes,
    required this.today,
  });

  final List<DateTime> week;
  final List<int> minutes;
  final DateTime today;

  static const _height = 56.0;

  @override
  Widget build(BuildContext context) {
    final most = minutes.fold(0, (a, b) => a > b ? a : b);
    return ExcludeSemantics(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final (i, day) in week.indexed)
            Padding(
              padding: const EdgeInsets.only(left: 6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    height: _height,
                    width: 16,
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: minutes[i] == 0
                          ? Container(
                              height: 3,
                              decoration: BoxDecoration(
                                color: TendraColors.line,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            )
                          : Container(
                              height: (_height * minutes[i] / most).clamp(
                                6.0,
                                _height,
                              ),
                              decoration: BoxDecoration(
                                color: TendraColors.sage,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    DateFormat('EEEEE').format(day),
                    style: TendraText.caption.copyWith(
                      color: day == today
                          ? TendraColors.forest
                          : TendraColors.muted,
                      fontWeight: day == today ? FontWeight.w800 : null,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Topics grouped by the student's own confidence rating. Information
/// only: it never changes scheduling or preparation (owner decision,
/// 4 Dec 2026).
class ConfidenceList extends StatelessWidget {
  const ConfidenceList({super.key, required this.topics});

  final List<TopicProgress> topics;

  @override
  Widget build(BuildContext context) {
    final levels = <(TopicConfidence?, String, int)>[
      (TopicConfidence.high, 'High', 3),
      (TopicConfidence.medium, 'Medium', 2),
      (TopicConfidence.low, 'Low', 1),
      (null, 'Not rated', 0),
    ];
    return Column(
      children: [
        for (final (confidence, label, filled) in levels)
          () {
            final names = [
              for (final t in topics)
                if (t.topic.confidence == confidence) t.topic.name,
            ];
            final listed = names.isEmpty ? 'No topics' : _joinWords(names);
            return Semantics(
              container: true,
              label: '$label: $listed.',
              excludeSemantics: true,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 132,
                      child: Row(
                        children: [
                          _ConfidenceMark(filled: filled),
                          const SizedBox(width: TendraSpace.s8),
                          Text(
                            label,
                            style: TendraText.caption.copyWith(
                              color: TendraColors.forest,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Text(
                        listed,
                        style: TendraText.bodyS.copyWith(
                          color: names.isEmpty
                              ? TendraColors.muted
                              : TendraColors.body,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }(),
      ],
    );
  }
}

/// Three small blocks: as many filled as the rating (outlined when none).
class _ConfidenceMark extends StatelessWidget {
  const _ConfidenceMark({required this.filled});

  final int filled;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 3; i++)
          Container(
            width: 13,
            height: 9,
            margin: const EdgeInsets.only(right: 3),
            decoration: BoxDecoration(
              color: i < filled ? TendraColors.forest : null,
              borderRadius: BorderRadius.circular(3),
              border: Border.all(
                color: i < filled ? TendraColors.forest : TendraColors.muted,
              ),
            ),
          ),
      ],
    );
  }
}

/// All leaves, then each exam's tree with a sentence (M23).
class LeavesSummary extends StatelessWidget {
  const LeavesSummary({super.key, required this.exams});

  final List<ExamProgress> exams;

  @override
  Widget build(BuildContext context) {
    final total = exams.fold(0, (sum, e) => sum + e.leaves);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          label: total == 1 ? '1 leaf so far.' : '$total leaves so far.',
          excludeSemantics: true,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text('$total', style: TendraText.numeralL),
              const SizedBox(width: TendraSpace.s8),
              Text(
                total == 1 ? 'leaf so far' : 'leaves so far',
                style: TendraText.body,
              ),
            ],
          ),
        ),
        for (final exam in exams) ...[
          const SizedBox(height: TendraSpace.s12),
          Row(
            children: [
              ExamTree(
                topicCount: exam.topics.length,
                leaves: exam.leaves,
                leavesToday: exam.leavesToday,
                size: 84,
              ),
              const SizedBox(width: TendraSpace.s16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(exam.item.exam.title, style: TendraText.titleS),
                    const SizedBox(height: TendraSpace.s4),
                    Text(_leavesLine(exam), style: TendraText.bodyS),
                  ],
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  static String _leavesLine(ExamProgress exam) {
    if (exam.leaves == 0) return 'No leaves yet.';
    final count = exam.leaves == 1 ? '1 leaf' : '${exam.leaves} leaves';
    if (exam.leavesToday == 0) return '$count.';
    return '$count, ${exam.leavesToday} of them today.';
  }
}
