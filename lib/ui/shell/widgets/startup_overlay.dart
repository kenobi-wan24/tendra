import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_motion.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';
import 'package:tendra/ui/core/ui/pip.dart';

/// Tendra's startup animation (SYS-01, approved 10 Dec 2026; made smoother
/// and livelier the same day after the phone test).
///
/// Android shows Pip's head peeking over a ground line the moment the app
/// is tapped (the launch screen in android/app/src/main/res). This overlay
/// starts from that same picture, then, in about 2.3 s:
///   1. the ground line stretches out and Pip springs up from behind it,
///      stretching on the way up and squashing a little as it lands;
///   2. Pip waves while "Tendra" appears letter by letter, then the
///      tagline;
///   3. a short hold, then everything drifts up and fades, revealing
///      Welcome or Home, which loaded underneath meanwhile.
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
    duration: const Duration(milliseconds: 2300),
  );
  bool _done = !TendraMotion.startupEnabled;
  bool _started = false;

  // Timeline, as parts of the 2.3 s.
  static const _line = Interval(0.0, 0.25, curve: Curves.easeOutCubic);
  static const _rise = Interval(0.06, 0.36, curve: Curves.easeOutBack);
  static const _land = Interval(0.30, 0.44, curve: Curves.easeOut);
  static const _letters = Interval(0.30, 0.56);
  static const _tagline = Interval(0.50, 0.66, curve: Curves.easeOutCubic);
  static const _exit = Interval(0.84, 1.0, curve: Curves.easeInCubic);

  late final _fade = ReverseAnimation(
    CurvedAnimation(parent: _c, curve: _exit),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_done || _started) return;
    _started = true;
    if (TendraMotion.reduced(context)) _c.value = _exit.begin;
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
          builder: (context, scene) =>
              IgnorePointer(ignoring: _c.value >= _exit.begin, child: scene),
          // FadeTransition fades without rebuilding the scene each frame.
          child: FadeTransition(
            opacity: _fade,
            // The overlay sits above the app's Navigator, so it needs its
            // own Material for text styles.
            child: Material(
              color: TendraColors.ivory,
              child: AnimatedBuilder(
                animation: _c,
                builder: (context, _) {
                  final v = _c.value;
                  final exit = _exit.transform(v);
                  return Transform.translate(
                    // Everything drifts up a little as it leaves.
                    offset: Offset(0, -16 * exit),
                    child: Stack(
                      children: [
                        Center(
                          child: _RisingPip(
                            line: _line.transform(v),
                            rise: _rise.transform(v),
                            land: _land.transform(v),
                          ),
                        ),
                        Align(
                          alignment: const Alignment(0, 0.34),
                          child: _Words(
                            letters: _letters.transform(v),
                            tagline: _tagline.transform(v),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// "Tendra", letter by letter, then the tagline. The letters fade in one
/// after another inside one text, so the word keeps its spacing.
class _Words extends StatelessWidget {
  const _Words({required this.letters, required this.tagline});

  final double letters;
  final double tagline;

  static const _word = 'Tendra';

  @override
  Widget build(BuildContext context) {
    final style = TendraText.headline.copyWith(fontSize: 46, height: 1);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Transform.translate(
          offset: Offset(0, 10 * (1 - Curves.easeOut.transform(letters))),
          child: Text.rich(
            TextSpan(
              children: [
                for (var i = 0; i < _word.length; i++)
                  TextSpan(
                    text: _word[i],
                    style: TextStyle(
                      color: TendraColors.ink.withValues(
                        alpha: ((letters * (_word.length + 2)) - i).clamp(
                          0.0,
                          1.0,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            style: style,
          ),
        ),
        const SizedBox(height: 10),
        Opacity(
          opacity: tagline,
          child: Transform.translate(
            offset: Offset(0, 8 * (1 - tagline)),
            child: Text(
              'Grow at your own pace.',
              style: TendraText.body.copyWith(color: TendraColors.muted),
            ),
          ),
        ),
      ],
    );
  }
}

/// Pip behind a ground line. At [rise] 0 only the head shows, exactly as
/// on the launch screen; at 1 Pip stands up out of the line.
class _RisingPip extends StatelessWidget {
  const _RisingPip({
    required this.line,
    required this.rise,
    required this.land,
  });

  /// How far the ground line has stretched out, 0 → 1.
  final double line;

  /// Pip's rise, 0 → 1 (overshoots a little: a spring).
  final double rise;

  /// The landing squash, 0 → 1 (0 before it starts).
  final double land;

  static const _width = 150.0;

  @override
  Widget build(BuildContext context) {
    const pipHeight = _width * PipFigure.aspect;
    // How much of Pip shows above the line: 66% at the start (the launch
    // screen), 92% at the end.
    final shown = 0.66 + 0.26 * rise;
    // Stretch while rising, squash a little on landing, then settle. Both
    // are 0 at the start, so the first frame matches the launch screen.
    final stretch = 0.07 * math.sin(rise.clamp(0.0, 1.0) * math.pi);
    final squash = 0.06 * math.sin(land * math.pi);
    final scaleY = 1 + stretch - squash;
    final scaleX = 1 - stretch * 0.6 + squash;

    return RepaintBoundary(
      child: SizedBox(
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
                      child: Transform(
                        alignment: Alignment.bottomCenter,
                        transform: Matrix4.diagonal3Values(scaleX, scaleY, 1),
                        child: const PipFigure(
                          width: _width,
                          look: PipLook.waving,
                          action: PipAction.wave,
                          showShadow: false,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Container(
              height: 2,
              // Starts at the launch screen's width and stretches out.
              width: _width * (0.9 + 0.25 * line),
              decoration: BoxDecoration(
                color: TendraColors.bark.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(1),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
