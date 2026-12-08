import 'package:flutter/material.dart';

import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';
import 'package:tendra/ui/core/themes/tendra_tokens.dart';
import 'package:tendra/ui/core/ui/load_segment.dart';

/// One day of the week as a track (Figma: "Tendra 2 / Week day row").
///
///   Mon   [###|###|        ]    60 of 90 min
///   2                                2 done
///
/// The full track is the minutes the student is available on THAT day, and
/// each block is one session. A fuller track means a busier day, and the
/// plan can never draw past the end of it: that is the daily-limit rule made
/// visible.
///
/// A day with no available minutes gets a dashed empty track and the word
/// "Unavailable".
class WeekDayRow extends StatelessWidget {
  const WeekDayRow({
    super.key,
    required this.weekday,
    required this.date,
    required this.availableMinutes,
    this.segments = const [],
    this.detail,
    this.isToday = false,
  });

  /// Short weekday, e.g. "Mon".
  final String weekday;

  /// Day of the month, e.g. "2".
  final String date;

  /// Study minutes the student has that day. Zero means unavailable.
  final int availableMinutes;

  /// The day's sessions, in order.
  final List<LoadSegmentData> segments;

  /// The states in words, e.g. "1 done, 1 moved". Colour never carries the
  /// meaning alone, so always pass this for a day that has sessions.
  final String? detail;

  final bool isToday;

  bool get isUnavailable => availableMinutes <= 0;

  /// Total planned minutes that day.
  int get plannedMinutes =>
      segments.fold(0, (total, segment) => total + segment.minutes);

  @override
  Widget build(BuildContext context) {
    // The side columns have fixed widths in Figma. They grow a little with
    // large system text (capped) so the words still fit.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Builder(
        builder: (context) {
          final scale = MediaQuery.textScalerOf(context).scale(1);
          final mainColor = isUnavailable
              ? TendraColors.muted
              : TendraColors.forest;

          return Container(
            padding: EdgeInsets.symmetric(
              vertical: TendraSpace.s12,
              horizontal: isToday ? 10 : 0,
            ),
            decoration: isToday
                ? BoxDecoration(
                    color: TendraColors.mint,
                    borderRadius: BorderRadius.circular(TendraRadius.button),
                  )
                : const BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: TendraColors.line),
                    ),
                  ),
            child: Row(
              children: [
                SizedBox(
                  width: 40 * scale,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        weekday,
                        maxLines: 1,
                        style: TendraText.caption.copyWith(
                          color: isToday ? TendraColors.forest : null,
                          fontWeight: isToday ? FontWeight.w700 : null,
                        ),
                      ),
                      Text(
                        date,
                        maxLines: 1,
                        style: TextStyle(
                          fontFamily: TendraFonts.serif,
                          fontSize: 24,
                          height: 28 / 24,
                          color: mainColor,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: TendraSpace.s12),
                Expanded(
                  child: isUnavailable ? const _DashedTrack() : _track(),
                ),
                const SizedBox(width: TendraSpace.s12),
                SizedBox(
                  width: 116 * scale,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        isUnavailable
                            ? 'Unavailable'
                            : '$plannedMinutes of $availableMinutes min',
                        maxLines: 1,
                        textAlign: TextAlign.right,
                        style: TendraText.label.copyWith(color: mainColor),
                      ),
                      Text(
                        isUnavailable
                            ? 'No study planned'
                            : (detail ?? 'No study planned'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.right,
                        style: TendraText.caption,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  /// The day's track: one block per session, then empty space for the
  /// minutes that are still free.
  ///
  /// `flex` shares the width in proportion to minutes, so a 30-minute block
  /// on a 90-minute day takes one third of the track.
  Widget _track() {
    final sessions = segments.where((segment) => segment.minutes > 0).toList();
    final freeMinutes = availableMinutes - plannedMinutes;

    // DecoratedBox paints the track's fill and outline behind the blocks
    // without shrinking them, so a planned block keeps its own full outline.
    return SizedBox(
      height: 16,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: TendraColors.surface,
          border: Border.all(color: TendraColors.line),
          borderRadius: BorderRadius.circular(5),
        ),
        child: Row(
          children: [
            for (var index = 0; index < sessions.length; index++) ...[
              if (index > 0) const SizedBox(width: 2),
              Expanded(
                flex: sessions[index].minutes,
                child: LoadSegment(sessions[index].state),
              ),
            ],
            if (freeMinutes > 0) Spacer(flex: freeMinutes),
          ],
        ),
      ),
    );
  }
}

/// Empty dashed outline for a day with no study time.
class _DashedTrack extends StatelessWidget {
  const _DashedTrack();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: 16,
      child: CustomPaint(painter: _DashedBorderPainter()),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter();

  static const double _dash = 4;
  static const double _gap = 3;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = TendraColors.line
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    final outline = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(0.75),
          const Radius.circular(5),
        ),
      );

    // Walk along the outline, drawing a short dash and then skipping a gap.
    for (final metric in outline.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + _dash), paint);
        distance += _dash + _gap;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter oldDelegate) => false;
}
