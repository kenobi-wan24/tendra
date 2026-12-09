import 'package:flutter/material.dart';

import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_motion.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';
import 'package:tendra/ui/core/ui/pip.dart';

/// Tendra's startup animation (SYS-01, approved 10 Dec 2026; timing
/// refined the same day after the phone test).
///
/// Android shows Pip's head peeking over a ground line the moment the app
/// is tapped (the launch screen in android/app/src/main/res). This overlay
/// starts from that same picture, then, in about 2 s:
///   1. Pip rises out from behind the line with a little bounce and waves;
///   2. "Tendra" and the tagline fade up below;
///   3. a short hold, then the overlay fades to reveal Welcome or Home,
///      which loaded underneath meanwhile.
///
/// Taps go to the app as soon as the fade starts. With "Remove animations"
/// on, the overlay simply fades out at once.
class StartupOverlay extends StatefulWidget {
  const StartupOverlay({super.key, required this.child});

  final Widget child;

  @override
  State<StartupOverlay> createState() => _StartupOverlayState();
}

class _StartupOverlayState extends State<StartupOverlay>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2100),
  );
  bool _done = !TendraMotion.startupEnabled;
  bool _started = false;

  // Timeline, as parts of the 2.1 s.
  static const _rise = Interval(0.05, 0.38, curve: Curves.easeOutBack);
  static const _words = Interval(0.32, 0.58, curve: Curves.easeOutCubic);
  static const _fade = Interval(0.82, 1.0, curve: Curves.easeIn);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_done || _started) return;
    _started = true;
    if (TendraMotion.reduced(context)) _c.value = _fade.begin;
    _c.forward().whenComplete(() {
      if (mounted) setState(() => _done = true);
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_done) return widget.child;
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final v = _c.value;
            final words = _words.transform(v);
            return IgnorePointer(
              ignoring: v >= _fade.begin,
              child: Opacity(
                opacity: 1 - _fade.transform(v),
                // The overlay sits above the app's Navigator, so it needs
                // its own Material for text styles (no yellow underlines).
                child: Material(
                  color: TendraColors.ivory,
                  child: Stack(
                    children: [
                      // Same place as the launch screen: the centre.
                      Center(child: _RisingPip(rise: _rise.transform(v))),
                      Align(
                        alignment: const Alignment(0, 0.32),
                        child: Opacity(
                          opacity: words.clamp(0.0, 1.0),
                          child: Transform.translate(
                            offset: Offset(0, 12 * (1 - words)),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Tendra',
                                  style: TendraText.headline.copyWith(
                                    fontSize: 44,
                                    height: 1,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Grow at your own pace.',
                                  style: TendraText.body.copyWith(
                                    color: TendraColors.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

/// Pip behind a ground line. At [rise] 0 only the head shows, exactly as
/// on the launch screen; at 1 Pip stands up out of the line.
class _RisingPip extends StatelessWidget {
  const _RisingPip({required this.rise});

  final double rise;

  static const _width = 150.0;

  @override
  Widget build(BuildContext context) {
    const pipHeight = _width * PipFigure.aspect;
    // How much of Pip shows above the line: 66% at the start (the launch
    // screen), 92% at the end. easeOutBack overshoots a little: a bounce.
    final shown = 0.66 + 0.26 * rise;
    return SizedBox(
      width: _width,
      // The same box as the launch screen's picture, so the ground line
      // does not move at the hand-over. Pip rises above it, unclipped.
      height: _width * 0.72,
      child: Stack(
        alignment: Alignment.bottomCenter,
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            top: -pipHeight,
            child: ClipRect(
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: 0,
                    bottom: -(pipHeight * (1 - shown)),
                    child: const PipFigure(
                      width: _width,
                      look: PipLook.waving,
                      action: PipAction.wave,
                      showShadow: false,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Container(
            height: 2,
            width: _width * 0.9,
            color: TendraColors.bark.withValues(alpha: 0.5),
          ),
        ],
      ),
    );
  }
}
