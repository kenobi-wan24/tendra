import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:tendra/ui/core/themes/tendra_colors.dart';

/// The sprout in a soft mint circle: Tendra's emblem on Welcome and the
/// sign-in screens.
///
/// Wrap it in a `Hero(tag: TendraEmblem.heroTag)` on each signed-out screen
/// and it flies from one screen to the next.
///
/// The emblem is decoration: the words beside it carry the meaning.
class TendraEmblem extends StatelessWidget {
  const TendraEmblem({super.key, this.size = 64, this.growth});

  /// Shared Hero tag, so the emblem flies between signed-out screens.
  static const heroTag = 'tendra-emblem';

  /// Circle diameter. The sprout scales with it.
  final double size;

  /// Optional 0 → 1 progress of the sprout growing in (Welcome entrance).
  /// The sprout rises from its base, overshoots a little, then sways once
  /// and settles. Null shows it fully grown.
  final Animation<double>? growth;

  static const _grow = Interval(0, 0.6, curve: Curves.easeOutBack);
  static const _appear = Interval(0, 0.25, curve: Curves.easeOut);
  static const _sway = Interval(0.5, 1);

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        // LayoutBuilder keeps the sprout in proportion while the emblem
        // changes size during a Hero flight.
        child: LayoutBuilder(
          builder: (context, box) {
            final diameter = box.biggest.shortestSide;
            final sprout = Icon(
              Icons.spa_outlined,
              size: diameter * 0.4,
              color: TendraColors.forest,
            );

            return DecoratedBox(
              decoration: const BoxDecoration(
                color: TendraColors.mint,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: growth == null
                    ? sprout
                    : AnimatedBuilder(
                        animation: growth!,
                        child: sprout,
                        builder: (context, child) {
                          final v = growth!.value;
                          final scale = 0.2 + 0.8 * _grow.transform(v);
                          final s = _sway.transform(v);
                          // One and a half gentle swings that fade out.
                          final angle =
                              0.08 * math.sin(s * math.pi * 3) * (1 - s);
                          return Opacity(
                            opacity: _appear.transform(v),
                            child: Transform(
                              alignment: Alignment.bottomCenter,
                              transform: Matrix4.identity()
                                ..rotateZ(angle)
                                ..scaleByDouble(scale, scale, 1, 1),
                              child: child,
                            ),
                          );
                        },
                      ),
              ),
            );
          },
        ),
      ),
    );
  }
}
