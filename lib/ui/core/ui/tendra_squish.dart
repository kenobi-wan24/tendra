import 'package:flutter/material.dart';

import 'package:tendra/ui/core/themes/tendra_motion.dart';

/// Makes its child press down a little while a finger is on it, then
/// bounce back when it is let go (owner request, 10 Dec 2026: playful,
/// Duolingo-like feedback).
///
/// It only changes how the child looks: taps still go to the child's own
/// button. With "Remove animations" turned on, nothing moves.
class TendraSquish extends StatefulWidget {
  const TendraSquish({
    super.key,
    required this.child,
    this.enabled = true,
    this.pressedScale = 0.95,
  });

  final Widget child;

  /// False for a disabled or busy button: it should not react.
  final bool enabled;

  /// How small the child gets while pressed.
  final double pressedScale;

  @override
  State<TendraSquish> createState() => _TendraSquishState();
}

class _TendraSquishState extends State<TendraSquish>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this);
  Animation<double> _scale = const AlwaysStoppedAnimation(1);

  bool get _active => widget.enabled && !TendraMotion.reduced(context);

  void _play(Animation<double> scale, Duration duration) {
    setState(() => _scale = scale);
    _controller
      ..duration = duration
      ..forward(from: 0);
  }

  void _down(PointerDownEvent _) {
    if (!_active) return;
    _play(
      Tween<double>(
        begin: _scale.value,
        end: widget.pressedScale,
      ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut)),
      TendraMotion.press,
    );
  }

  // Let go: it springs a little past full size, then settles.
  void _up(PointerEvent _) {
    if (_scale.value == 1) return;
    _play(
      TweenSequence<double>([
        TweenSequenceItem(
          tween: Tween<double>(
            begin: _scale.value,
            end: 1.04,
          ).chain(CurveTween(curve: Curves.easeOut)),
          weight: 45,
        ),
        TweenSequenceItem(
          tween: Tween<double>(
            begin: 1.04,
            end: 1,
          ).chain(CurveTween(curve: Curves.easeInOut)),
          weight: 55,
        ),
      ]).animate(_controller),
      TendraMotion.screen,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: _down,
      onPointerUp: _up,
      onPointerCancel: _up,
      child: ScaleTransition(scale: _scale, child: widget.child),
    );
  }
}
