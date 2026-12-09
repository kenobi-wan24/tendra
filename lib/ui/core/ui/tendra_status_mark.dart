import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';

/// What the student sees for a study session's state.
///
/// This is a display state only. The stored session status (DEC-001, M20)
/// is mapped to one of these when sessions are built.
///
/// House rule: status is always a mark plus words. Colour never carries the
/// meaning alone, so every state has its own shape and its own [words].
enum TendraStatus {
  /// A sage leaf.
  done('Done', 'assets/status/done.svg'),

  /// A forest ring.
  planned('Planned', 'assets/status/planned.svg'),

  /// A half-filled ring.
  partlyDone('Partly done', 'assets/status/partly_done.svg'),

  /// A broken bark ring with pause bars.
  interrupted('Interrupted', 'assets/status/interrupted.svg'),

  /// A bark disc with an arrow.
  moved('Moved', 'assets/status/moved.svg'),

  /// A bark ring with a small diagonal slash: the session's time passed
  /// and the student confirmed it did not happen (approved 9 Dec 2026).
  /// Not the interrupted mark: an interrupted session was started.
  missed('Missed', 'assets/status/missed.svg'),

  /// A sunlight disc with "?".
  needsConfirmation(
    'Confirm what happened',
    'assets/status/needs_confirmation.svg',
  );

  const TendraStatus(this.words, this.asset);

  /// The shortest words for this state. Rows usually say more, for example
  /// "Moved here from Tue, 4:00 PM".
  final String words;

  /// The SVG mark exported from Figma.
  final String asset;

  /// Colour of the status words.
  Color get wordColor => switch (this) {
    TendraStatus.interrupted ||
    TendraStatus.moved ||
    TendraStatus.missed => TendraColors.bark,
    TendraStatus.planned ||
    TendraStatus.needsConfirmation => TendraColors.forest,
    TendraStatus.done || TendraStatus.partlyDone => TendraColors.forestLight,
  };
}

/// The status mark on its own (Figma: "Tendra 2 / Status node").
///
/// Always show words near it: use [TendraStatusLabel], or put the status
/// text next to it as the session row does.
class TendraStatusMark extends StatelessWidget {
  const TendraStatusMark(this.status, {super.key, this.size = 24});

  final TendraStatus status;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      status.asset,
      width: size,
      height: size,
      // The words next to the mark are what a screen reader reads.
      excludeFromSemantics: true,
    );
  }
}

/// A status mark followed by words (Figma: "Tendra 2 / Status label").
class TendraStatusLabel extends StatelessWidget {
  const TendraStatusLabel(this.status, {super.key, this.text});

  final TendraStatus status;

  /// Words with more detail, e.g. "Interrupted at 12 of 30 min".
  /// Defaults to the state's own [TendraStatus.words].
  final String? text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        TendraStatusMark(status, size: 18),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            text ?? status.words,
            style: TendraText.label.copyWith(color: status.wordColor),
          ),
        ),
      ],
    );
  }
}
