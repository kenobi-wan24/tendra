import 'package:flutter/material.dart';

import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/ui/pip.dart';

/// Pip's poses (Figma: "Pip / Pose"). Each is an SVG exported from Figma.
enum PipPose {
  greeting('assets/pip/greeting.svg'),
  reading('assets/pip/reading.svg'),
  studying('assets/pip/studying.svg'),
  sitting('assets/pip/sitting.svg'),
  celebrating('assets/pip/celebrating.svg'),

  /// Hood up, eyes down. Only for the focus screen before the timer starts
  /// or while it is paused. Never while the timer runs.
  focusing('assets/pip/focusing.svg'),

  /// Hood down. A rest state, not a customisation.
  resting('assets/pip/resting.svg');

  const PipPose(this.asset);

  /// The first Pip's drawing (before the 10 Dec 2026 redesign). Kept for
  /// reference; the niche now draws the new Pip ([PipFigure]).
  final String asset;

  /// How the new Pip looks and moves in this pose. Waving and celebrating
  /// are drawn; the other poses use the calm look until their own drawings
  /// come after the demo.
  (PipLook, PipAction) get motion => switch (this) {
    PipPose.greeting => (PipLook.waving, PipAction.wave),
    PipPose.celebrating => (PipLook.celebrating, PipAction.hop),
    _ => (PipLook.calm, PipAction.pop),
  };
}

/// The three sizes of Pip's window.
enum PipNicheSize {
  /// 168 x 184: empty states, completion, Profile.
  large(168, 184, 2),

  /// 112 x 124: the Home greeting.
  medium(112, 124, 2),

  /// 64 x 72: a short reassurance, e.g. in recovery.
  small(64, 72, 1.5);

  const PipNicheSize(this.width, this.height, this.groundLine);

  final double width;
  final double height;

  /// Thickness of the bark line Pip stands on.
  final double groundLine;
}

/// Pip in an arch window on a bark ground line (Figma: "Tendra 2 / Pip
/// niche").
///
/// This is the ONLY way Pip appears, and at most once per screen. Never put
/// Pip in a list, the navigation bar or a chart.
class PipNiche extends StatelessWidget {
  const PipNiche({
    super.key,
    this.size = PipNicheSize.large,
    this.pose = PipPose.greeting,
    this.lively = false,
  });

  final PipNicheSize size;
  final PipPose pose;

  /// Pip hops or waves again every few seconds (Home only, owner request
  /// 10 Dec 2026). Tapping Pip always makes it hop.
  final bool lively;

  @override
  Widget build(BuildContext context) {
    // Sizes taken from Figma: Pip is 90% of the window's width, centred,
    // and stands so that 7% of the drawing (its soft shadow) falls below
    // the ground line and is clipped away.
    final pipWidth = size.width * 0.9;

    // Pip is decoration. The words on the screen carry the meaning.
    return ExcludeSemantics(
      child: SizedBox(
        width: size.width,
        height: size.height,
        child: ClipRRect(
          // An arch: the top corners are half the width.
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(size.width / 2),
          ),
          child: Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              const Positioned.fill(
                child: ColoredBox(color: TendraColors.mint),
              ),
              Positioned(
                left: (size.width - pipWidth) / 2,
                bottom: -pipWidth * 0.07,
                child: PipFigure(
                  // A new pose restarts Pip's action.
                  key: ValueKey(pose),
                  width: pipWidth,
                  look: pose.motion.$1,
                  action: pose.motion.$2,
                  showShadow: false,
                  actionEvery: lively ? const Duration(seconds: 7) : null,
                ),
              ),
              // The ground line is drawn last, on top of Pip's feet.
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: size.groundLine,
                child: const ColoredBox(color: TendraColors.bark),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
