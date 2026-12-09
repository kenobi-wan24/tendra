import 'package:flutter/material.dart';

import 'package:tendra/ui/core/themes/tendra_colors.dart';

/// The state of one session block inside a day's track.
enum LoadState { done, partlyDone, planned, moved, needsConfirmation, missed }

/// One session's block and its length, for a [WeekDayRow] track.
class LoadSegmentData {
  const LoadSegmentData({required this.minutes, required this.state});

  /// Planned length of the session in minutes.
  final int minutes;
  final LoadState state;
}

/// One block per session inside a day track (Figma: "Tendra 2 / Load
/// segment"). The parent decides the width: minutes divided by the day's
/// available minutes.
///
/// Colour is always backed by words in the same row, e.g. "2 done, 1 moved".
class LoadSegment extends StatelessWidget {
  const LoadSegment(this.state, {super.key});

  final LoadState state;

  @override
  Widget build(BuildContext context) {
    final color = switch (state) {
      LoadState.done => TendraColors.sage,
      LoadState.partlyDone => TendraColors.sage.withValues(alpha: 0.5),
      LoadState.planned => TendraColors.mint,
      LoadState.moved => TendraColors.bark.withValues(alpha: 0.75),
      LoadState.needsConfirmation => TendraColors.sunlight,
      // An empty block: the time was there, nothing was studied.
      LoadState.missed => TendraColors.surface,
    };

    return Container(
      height: 16,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(4),
        // Planned blocks are outlined so they read as "not started yet".
        border: switch (state) {
          LoadState.planned => Border.all(color: TendraColors.forestLight),
          LoadState.missed => Border.all(color: TendraColors.bark),
          _ => null,
        },
      ),
    );
  }
}
