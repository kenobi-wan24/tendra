import 'package:flutter/material.dart';

import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';
import 'package:tendra/ui/core/themes/tendra_tokens.dart';
import 'package:tendra/ui/core/ui/tendra_button.dart';
import 'package:tendra/ui/core/ui/tendra_status_mark.dart';

/// One study session in a day's schedule (Figma: "Tendra 2 / Session row").
///
///   9:00 AM  (mark)  Genetics
///   30 min     |     Biology Unit Test
///              |     Done, 30 focused minutes
///
/// Three columns: a time gutter, a stem (a thin line with the status mark on
/// it) and the content. Rows sit directly on the page, with no card.
///
/// The row only draws what it is given. Working out the status, the words
/// and the minutes is the ViewModel's job.
class SessionRow extends StatelessWidget {
  const SessionRow({
    super.key,
    required this.time,
    required this.duration,
    required this.topic,
    required this.exam,
    required this.status,
    this.statusText,
    this.minutesDone,
    this.minutesPlanned,
    this.isUpNext = false,
    this.onStart,
    this.startLabel = 'Start session',
  });

  /// Start time, already formatted, e.g. "9:00 AM".
  final String time;

  /// Planned length, already formatted, e.g. "30 min".
  final String duration;

  final String topic;
  final String exam;
  final TendraStatus status;

  /// Status in words, e.g. "Moved here from Tue, 4:00 PM".
  /// Defaults to the status's own short words.
  final String? statusText;

  /// For a partly done session: focused minutes so far and the planned
  /// total. When both are given, a thin minutes track is drawn.
  final int? minutesDone;
  final int? minutesPlanned;

  /// The next session to study. Its content sits in a mint panel that holds
  /// the screen's one primary button.
  final bool isUpNext;

  /// Called when the student taps the start button (up next only).
  final VoidCallback? onStart;
  final String startLabel;

  static const double _gutterWidth = 68;
  static const double _stemWidth = 30;

  bool get _isDone => status == TendraStatus.done;

  /// The stem turns sage once study time has been recorded on the session.
  Color get _stemColor => _isDone || status == TendraStatus.partlyDone
      ? TendraColors.sage
      : TendraColors.line;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // The stem line runs the full height of the row, so the lines of
        // rows stacked in a list join up into one branch.
        Positioned(
          left: _gutterWidth + 11,
          top: 0,
          bottom: 0,
          width: 2,
          child: ColoredBox(color: _stemColor),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: _gutterWidth, child: _timeGutter()),
            SizedBox(
              width: _stemWidth,
              child: Align(
                alignment: Alignment.topLeft,
                child: TendraStatusMark(status),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: TendraSpace.s24),
                child: isUpNext ? _upNextPanel() : _content(),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _timeGutter() {
    return Padding(
      padding: const EdgeInsets.only(top: 2, right: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Shrinks instead of overflowing when system text is large.
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              time,
              maxLines: 1,
              style: TendraText.label.copyWith(
                color: isUpNext ? TendraColors.forest : TendraColors.body,
              ),
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(duration, maxLines: 1, style: TendraText.caption),
          ),
        ],
      ),
    );
  }

  /// Topic, exam and status words.
  Widget _content() {
    final done = minutesDone;
    final planned = minutesPlanned;
    final showTrack =
        status == TendraStatus.partlyDone &&
        done != null &&
        planned != null &&
        planned > 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          topic,
          // Finished topics step back so the eye goes to what is left.
          style: TendraText.titleS.copyWith(
            color: _isDone ? TendraColors.muted : TendraColors.forest,
          ),
        ),
        const SizedBox(height: TendraSpace.s4),
        Text(exam, style: TendraText.bodyS.copyWith(color: TendraColors.muted)),
        const SizedBox(height: 10),
        Text(
          statusText ?? status.words,
          style: TendraText.label.copyWith(color: status.wordColor),
        ),
        if (showTrack) ...[
          const SizedBox(height: TendraSpace.s4),
          _MinutesTrack(fraction: done / planned),
        ],
      ],
    );
  }

  Widget _upNextPanel() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: const BoxDecoration(
        color: TendraColors.mint,
        // The small top-left corner points back at the stem.
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(4),
          topRight: Radius.circular(TendraRadius.card),
          bottomLeft: Radius.circular(TendraRadius.card),
          bottomRight: Radius.circular(TendraRadius.card),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(topic, style: TendraText.titleS),
          const SizedBox(height: TendraSpace.s4),
          Text(
            exam,
            style: TendraText.bodyS.copyWith(color: TendraColors.muted),
          ),
          const SizedBox(height: 10),
          Text(
            statusText ?? 'Planned, up next',
            style: TendraText.label.copyWith(color: TendraColors.forest),
          ),
          const SizedBox(height: TendraSpace.s16),
          TendraPrimaryButton(
            label: startLabel,
            onPressed: onStart,
            expand: false,
          ),
        ],
      ),
    );
  }
}

/// Thin bar under a partly done session: focused minutes out of planned.
class _MinutesTrack extends StatelessWidget {
  const _MinutesTrack({required this.fraction});

  final double fraction;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(2),
      child: SizedBox(
        width: 140,
        height: 4,
        child: ColoredBox(
          color: TendraColors.line,
          child: FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: fraction.clamp(0.0, 1.0),
            child: const ColoredBox(color: TendraColors.sage),
          ),
        ),
      ),
    );
  }
}
