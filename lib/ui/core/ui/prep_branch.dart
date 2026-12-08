import 'package:flutter/material.dart';

import 'package:tendra/ui/core/themes/tendra_colors.dart';

/// One topic's study time, for a [PrepBranch].
class PrepTopic {
  const PrepTopic({
    required this.studiedMinutes,
    required this.estimatedMinutes,
  });

  /// Focused minutes recorded on the topic so far.
  final int studiedMinutes;

  /// The student's own estimate for the topic.
  final int estimatedMinutes;

  /// Studied divided by estimated, kept between 0 and 1.
  ///
  /// Studying longer than the estimate still shows a full segment, never
  /// more. A topic with no estimate shows as empty.
  double get fraction {
    if (estimatedMinutes <= 0) return 0;
    return (studiedMinutes / estimatedMinutes).clamp(0.0, 1.0);
  }
}

/// Preparation progress for one exam (Figma: "Tendra 2 / Prep branch").
///
/// One segment per topic, each filled by studied / estimated minutes. It
/// shows where the work is. It is NOT a mastery score.
///
/// The widget is driven only by the values it is given: pass the topics and
/// it draws them. Put a sentence next to it that says the same thing in
/// words, e.g. "57% of planned study time done".
class PrepBranch extends StatelessWidget {
  const PrepBranch({super.key, required this.topics});

  final List<PrepTopic> topics;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        height: 8,
        child: Row(
          children: [
            for (var index = 0; index < topics.length; index++) ...[
              if (index > 0) const SizedBox(width: 4),
              Expanded(child: _TopicSegment(fraction: topics[index].fraction)),
            ],
          ],
        ),
      ),
    );
  }
}

class _TopicSegment extends StatelessWidget {
  const _TopicSegment({required this.fraction});

  final double fraction;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(3),
      child: SizedBox(
        height: 6,
        child: ColoredBox(
          color: TendraColors.line,
          child: FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: fraction,
            child: const ColoredBox(color: TendraColors.sage),
          ),
        ),
      ),
    );
  }
}
