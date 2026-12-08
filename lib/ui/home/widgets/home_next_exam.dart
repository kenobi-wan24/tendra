import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:tendra/routing/routes.dart';
import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';
import 'package:tendra/ui/core/themes/tendra_tokens.dart';
import 'package:tendra/ui/core/ui/exam_tree.dart';
import 'package:tendra/ui/core/ui/prep_branch.dart';
import 'package:tendra/ui/home/view_models/home_view_model.dart';

/// "NEXT EXAM": the exam's tree beside its countdown, on a hairline (not a
/// card). Tapping it opens the exam's topics.
///
///   NEXT EXAM
///   (tree)   8 days to go
///            Biology Unit Test
///            Saturday, 12 December
///            [====][==  ][    ]
///            0% of planned study time done
///   3 topic branches. Every 30 focused minutes grows a leaf.
class HomeNextExam extends StatelessWidget {
  const HomeNextExam({super.key, required this.state, this.treeGrowth});

  final HomeUiState state;

  /// Optional entrance for the tree (branches grow, leaves open).
  final Animation<double>? treeGrowth;

  @override
  Widget build(BuildContext context) {
    final item = state.nextExam!;
    final exam = item.exam;
    final topics = state.nextExamTopics;
    final percent = state.preparedPercent;
    final days = item.daysLeft;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('NEXT EXAM', style: TendraText.overline),
        const SizedBox(height: TendraSpace.s8),
        InkWell(
          onTap: () => context.push(Routes.examTopics(exam.id)),
          borderRadius: BorderRadius.circular(TendraRadius.input),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: TendraSpace.s12),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: TendraColors.line)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    ExamTree(
                      topicCount: topics.length,
                      leaves: state.leaves,
                      leavesToday: state.leavesToday,
                      size: 112,
                      growth: treeGrowth,
                    ),
                    const SizedBox(width: TendraSpace.s16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _Countdown(days: days),
                          const SizedBox(height: TendraSpace.s8),
                          Text(exam.title, style: TendraText.titleS),
                          const SizedBox(height: 2),
                          Text(
                            DateFormat('EEEE, d MMMM').format(exam.examDate),
                            style: TendraText.bodyS.copyWith(
                              color: TendraColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.only(bottom: TendraSpace.s24),
                      child: Icon(
                        Icons.chevron_right,
                        color: TendraColors.muted,
                      ),
                    ),
                  ],
                ),
                if (topics.isNotEmpty) ...[
                  const SizedBox(height: TendraSpace.s16),
                  PrepBranch(
                    topics: [
                      for (final topic in topics)
                        PrepTopic(
                          // Sessions arrive in Feature Group 7. Until then
                          // no topic has studied minutes.
                          studiedMinutes: 0,
                          estimatedMinutes: topic.estimatedMinutes,
                        ),
                    ],
                  ),
                ],
                if (percent != null) ...[
                  const SizedBox(height: TendraSpace.s8),
                  Text(
                    '$percent% of planned study time done',
                    style: TendraText.caption.copyWith(
                      color: TendraColors.body,
                    ),
                  ),
                ],
                const SizedBox(height: TendraSpace.s8),
                Text(_treeSentence(), style: TendraText.caption),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// The tree in words, so the drawing never carries meaning alone.
  String _treeSentence() {
    final count = state.nextExamTopics.length;
    if (count == 0) {
      return 'No branches yet. Each topic you add grows one.';
    }
    final branches = '$count topic ${count == 1 ? 'branch' : 'branches'}.';
    final drawnNote = count > ExamTree.maxBranches
        ? ' The tree shows the first ${ExamTree.maxBranches}.'
        : '';
    if (state.leaves == 0) {
      return '$branches Every 30 focused minutes grows a leaf.$drawnNote';
    }
    final today = state.leavesToday > 0
        ? ', ${state.leavesToday} of them today'
        : '';
    final leafWord = state.leaves == 1 ? 'leaf' : 'leaves';
    return '$branches ${state.leaves} $leafWord grown$today.$drawnNote';
  }
}

/// "8 days to go", with the number in large serif numerals.
class _Countdown extends StatelessWidget {
  const _Countdown({required this.days});

  final int days;

  @override
  Widget build(BuildContext context) {
    if (days == 0) {
      return const Text('The exam is today', style: TendraText.section);
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text('$days', style: TendraText.numeralL),
        const SizedBox(width: TendraSpace.s8),
        Flexible(
          child: Text(
            days == 1 ? 'day to go' : 'days to go',
            style: TendraText.bodyS.copyWith(color: TendraColors.muted),
          ),
        ),
      ],
    );
  }
}
