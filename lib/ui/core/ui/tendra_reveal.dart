import 'package:flutter/material.dart';

import 'package:tendra/ui/core/themes/tendra_motion.dart';

/// Fades a child in and slides it into place during one slice of a shared
/// entrance [animation], so several widgets can arrive one after another
/// from a single controller.
///
/// [begin] and [end] are fractions of the whole entrance (0 to 1).
///
/// The slice is worked out on every frame instead of with a CurvedAnimation,
/// so rebuilding the parent never adds listeners.
class TendraReveal extends StatelessWidget {
  const TendraReveal({
    super.key,
    required this.animation,
    required this.child,
    this.begin = 0,
    this.end = 1,
    this.offset = const Offset(0, 16),
    this.scaleFrom = 1,
  });

  final Animation<double> animation;
  final Widget child;
  final double begin;
  final double end;

  /// Where the child starts, relative to its final place, in pixels.
  final Offset offset;

  /// Starting size, e.g. 0.85 to grow into place. 1 means no scaling.
  final double scaleFrom;

  @override
  Widget build(BuildContext context) {
    final interval = Interval(begin, end, curve: TendraMotion.enter);
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) {
        final t = interval.transform(animation.value);
        Widget result = Transform.translate(
          offset: offset * (1 - t),
          child: child,
        );
        if (scaleFrom != 1) {
          result = Transform.scale(
            scale: scaleFrom + (1 - scaleFrom) * t,
            child: result,
          );
        }
        return Opacity(opacity: t, child: result);
      },
    );
  }
}
