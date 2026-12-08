import 'package:flutter/material.dart';

import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';
import 'package:tendra/ui/core/themes/tendra_tokens.dart';
import 'package:tendra/ui/core/ui/prep_branch.dart';

/// An upcoming exam as a ledger line (Figma: "Tendra 2 / Exam countdown").
///
///   8            Biology Unit Test
///   days to go   Thursday, 12 November
///                [====  ][===   ][=     ]
///                57% of planned study time done
///
/// It sits on a hairline, not in a card.
class ExamCountdown extends StatelessWidget {
  const ExamCountdown({
    super.key,
    required this.daysLeft,
    required this.examTitle,
    required this.dateLabel,
    this.topics = const [],
    this.prepCaption,
    this.onTap,
  });

  /// Whole days until the exam date.
  final int daysLeft;

  final String examTitle;

  /// The exam date, already formatted, e.g. "Thursday, 12 November".
  final String dateLabel;

  /// One entry per topic, for the prep branch. Empty hides the branch.
  final List<PrepTopic> topics;

  /// The prep branch in words, e.g. "57% of planned study time done".
  /// The ViewModel works this out from real minutes. Never invent it.
  final String? prepCaption;

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final caption = prepCaption;

    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: TendraSpace.s16),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: TendraColors.line)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 76),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('$daysLeft', style: TendraText.numeralL),
                  Text(
                    daysLeft == 1 ? 'day to go' : 'days to go',
                    style: TendraText.caption,
                  ),
                ],
              ),
            ),
            const SizedBox(width: TendraSpace.s16),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: TendraSpace.s4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(examTitle, style: TendraText.titleS),
                    const SizedBox(height: 6),
                    Text(
                      dateLabel,
                      style: TendraText.bodyS.copyWith(
                        color: TendraColors.muted,
                      ),
                    ),
                    if (topics.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      PrepBranch(topics: topics),
                    ],
                    if (caption != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        caption,
                        style: TendraText.caption.copyWith(
                          color: TendraColors.body,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
