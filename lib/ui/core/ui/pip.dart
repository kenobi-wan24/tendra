import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:tendra/ui/core/themes/tendra_motion.dart';

/// What Pip does once when it appears, or when tapped (owner request,
/// 10 Dec 2026: "animations like Duolingo").
enum PipAction {
  /// The right arm waves twice: the Home greeting.
  wave,

  /// A squash, a hop and sparkles: a finished session.
  hop,

  /// Pip pops up from below with a little overshoot: startup, empty states.
  pop,

  /// Nothing: Pip is simply there.
  none,
}

/// How Pip looks in one pose.
class PipLook {
  const PipLook({
    this.raisedArm = false,
    this.happyEyes = false,
    this.openMouth = false,
    this.sparkles = false,
  });

  /// Right arm up (waving or cheering) instead of resting.
  final bool raisedArm;

  /// Closed, smiling eyes instead of open ones.
  final bool happyEyes;
  final bool openMouth;
  final bool sparkles;

  static const waving = PipLook(raisedArm: true);
  static const celebrating = PipLook(
    raisedArm: true,
    happyEyes: true,
    openMouth: true,
    sparkles: true,
  );
  static const calm = PipLook();
}

/// Pip, Tendra's study companion (redesign approved 10 Dec 2026, "Peeking
/// Pip"): a round cream body, a two-leaf sprout, a leaf cape and a badge.
///
/// Drawn as separate layers on one 120 x 130 canvas, so each part can move
/// on its own:
/// - once, when Pip appears or is tapped: [action];
/// - then a gentle idle while on screen: breathing, a blink every few
///   seconds, a small sprout sway (owner decision, 10 Dec 2026: Pip may
///   loop, as an exception to "every animation stops").
///
/// With "Remove animations" on, Pip is still. Pip is decoration: screen
/// readers skip it, and the words around it carry the meaning.
class PipFigure extends StatefulWidget {
  const PipFigure({
    super.key,
    this.width = 120,
    this.look = PipLook.calm,
    this.action = PipAction.pop,
    this.idle = true,
    this.showShadow = true,
    this.actionEvery,
  });

  /// Pip's width. The height follows (130 / 120 of it).
  final double width;
  final PipLook look;
  final PipAction action;

  /// Breathing, blinking and sway after the action.
  final bool idle;

  /// The soft ground shadow under Pip's feet.
  final bool showShadow;

  /// When set, Pip does a small action again this often while on screen
  /// (a hop, then its own action, in turn). Used on Home so Pip feels
  /// alive. Off in tests and with "Remove animations".
  final Duration? actionEvery;

  static const aspect = 130 / 120;

  @override
  State<PipFigure> createState() => _PipFigureState();
}

class _PipFigureState extends State<PipFigure> with TickerProviderStateMixin {
  late final _idle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 4800),
  );
  late final _act = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  bool _started = false;

  /// The action playing now: the first one, a tap's hop, or an encore.
  late PipAction _current = widget.action;
  Timer? _encore;
  int _encores = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (TendraMotion.reduced(context)) {
      _act.value = 1;
      return;
    }
    _play(widget.action);
    if (widget.idle && TendraMotion.loopsEnabled) _idle.repeat();
    final every = widget.actionEvery;
    if (every != null && TendraMotion.loopsEnabled) {
      _encore = Timer.periodic(every, (_) {
        if (!mounted || _act.isAnimating) return;
        _encores++;
        _play(_encores.isOdd ? PipAction.hop : widget.action);
      });
    }
  }

  void _play(PipAction action) {
    if (action == PipAction.none || TendraMotion.reduced(context)) {
      _act.value = 1;
      return;
    }
    // The builder reads this on every frame of the action.
    _current = action;
    _act.duration = action == PipAction.pop
        ? const Duration(milliseconds: 600)
        : const Duration(milliseconds: 900);
    _act.forward(from: 0);
  }

  /// A tap always gets a happy hop.
  void _tapped() => _play(PipAction.hop);

  @override
  void dispose() {
    _encore?.cancel();
    _idle.dispose();
    _act.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.width;
    final h = w * PipFigure.aspect;
    final s = w / 120;
    final look = widget.look;

    // One layer: an SVG the size of the whole canvas.
    Widget layer(String body) => SvgPicture.string(
      '<svg viewBox="0 0 120 130" xmlns="http://www.w3.org/2000/svg">'
      '$body</svg>',
      width: w,
      height: h,
    );

    final shadow = layer(PipArt.shadow);
    final cape = layer(PipArt.cape);
    final body = layer(PipArt.body);
    final eyes = layer(look.happyEyes ? PipArt.eyesHappy : PipArt.eyesOpen);
    final mouth = layer(look.openMouth ? PipArt.mouthOpen : PipArt.mouthSmile);
    final arm = layer(look.raisedArm ? PipArt.armRaised : PipArt.armDown);
    final sprout = layer(PipArt.sprout);
    final sparkles = look.sparkles ? layer(PipArt.sparkles) : null;

    Widget at(Offset pivot, Matrix4 m, Widget child) =>
        Transform(transform: m, origin: pivot * s, child: child);

    return ExcludeSemantics(
      child: GestureDetector(
        onTap: _tapped,
        child: SizedBox(
          width: w,
          height: h,
          child: AnimatedBuilder(
            animation: Listenable.merge([_idle, _act]),
            builder: (context, _) {
              final t = _idle.value;
              final a = _act.value;
              // Idle: one breath every 1.6 s, a blink near the end of each
              // loop, and a slow sway of the sprout.
              final breath = 1 + 0.022 * math.sin(t * 2 * math.pi * 3);
              final blink = (t > 0.86 && t < 0.9) ? 0.12 : 1.0;
              final sway = 0.07 * math.sin(t * 2 * math.pi);
              // A soft float, and a glance to one side mid-loop.
              final bob = -1.6 * math.sin(t * 2 * math.pi * 2);
              final glance = (t > 0.42 && t < 0.62)
                  ? 2.2 * math.sin((t - 0.42) / 0.2 * math.pi)
                  : 0.0;

              // The action.
              var lift = bob;
              var squashX = 1.0;
              var squashY = 1.0;
              var armTurn = 0.0;
              var popScale = 1.0;
              var popOpacity = 1.0;
              var sparkle = 0.0;
              switch (_current) {
                case PipAction.wave:
                  armTurn = a >= 1 ? 0 : -0.42 * math.sin(a * 4 * math.pi);
                case PipAction.hop:
                  // Squash, jump, land, settle.
                  if (a < 0.2) {
                    final k = a / 0.2;
                    squashX = 1 + 0.08 * k;
                    squashY = 1 - 0.1 * k;
                  } else if (a < 0.8) {
                    final k = (a - 0.2) / 0.6;
                    lift = -24 * math.sin(k * math.pi);
                    squashX = 1.08 - 0.13 * math.sin(k * math.pi);
                    squashY = 0.9 + 0.16 * math.sin(k * math.pi);
                  } else {
                    final k = (a - 0.8) / 0.2;
                    squashX = 1 + 0.05 * (1 - k);
                    squashY = 1 - 0.05 * (1 - k);
                  }
                  sparkle = a >= 1
                      ? 1.0
                      : math.sin(a * math.pi).clamp(0.0, 1.0);
                  armTurn = a >= 1 ? 0 : -0.25 * math.sin(a * 6 * math.pi);
                case PipAction.pop:
                  final k = TendraMotion.pop.transform(a.clamp(0.0, 1.0));
                  popScale = 0.6 + 0.4 * k;
                  lift = 36 * (1 - k);
                  popOpacity = Curves.easeOut.transform(a.clamp(0.0, 1.0));
                case PipAction.none:
                  break;
              }

              const feet = Offset(60, 118);
              final whole = Matrix4.identity()
                ..translateByDouble(0, lift * s, 0, 1)
                ..scaleByDouble(squashX * popScale, squashY * popScale, 1, 1);

              return Stack(
                clipBehavior: Clip.none,
                children: [
                  if (widget.showShadow) shadow,
                  Opacity(
                    opacity: popOpacity,
                    child: at(
                      feet,
                      whole,
                      Stack(
                        children: [
                          if (sparkles != null)
                            Opacity(opacity: sparkle, child: sparkles),
                          at(
                            feet,
                            Matrix4.diagonal3Values(1, breath, 1),
                            Stack(
                              children: [
                                cape,
                                body,
                                Transform.translate(
                                  offset: Offset(glance * s, 0),
                                  child: at(
                                    const Offset(60, 66),
                                    Matrix4.diagonal3Values(1, blink, 1),
                                    eyes,
                                  ),
                                ),
                                mouth,
                                at(
                                  const Offset(86, 86),
                                  Matrix4.rotationZ(armTurn),
                                  arm,
                                ),
                                at(
                                  const Offset(60, 42),
                                  Matrix4.rotationZ(sway),
                                  sprout,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Pip's drawing, layer by layer, on a 120 x 130 canvas. The colours are
/// Pip's own (TendraColors.pip*, plus sunlight for the badge) and are used
/// nowhere else. The app icon and launch screen are drawn from the same
/// shapes.
abstract final class PipArt {
  static const _cream = '#F8EBD0';
  static const _outline = '#7A5444';
  static const _shade = '#5E8250';
  static const _light = '#A9C29A';
  static const _blush = '#E8A38A';
  static const _sun = '#E9BA52';
  static const _ink = '#2B2B2B';

  static const shadow =
      '<ellipse cx="60" cy="121" rx="30" ry="4" fill="#E2DACB"/>';

  static const cape =
      '<path d="M34 80 Q18 104 30 116 Q46 106 50 96Z" fill="$_shade" '
      'stroke="$_outline" stroke-width="2"/>'
      '<path d="M86 80 Q102 104 90 116 Q74 106 70 96Z" fill="$_shade" '
      'stroke="$_outline" stroke-width="2"/>';

  static const body =
      '<path d="M60 40 C88 40 98 62 96 84 C94 106 80 116 60 116 C40 116 26 '
      '106 24 84 C22 62 32 40 60 40Z" fill="$_cream" stroke="$_outline" '
      'stroke-width="2.5"/>'
      '<ellipse cx="29" cy="92" rx="6.5" ry="9.5" transform="rotate(20 29 92)" '
      'fill="$_cream" stroke="$_outline" stroke-width="2"/>'
      '<path d="M34 84 Q60 96 86 84 L84 92 Q60 103 36 92Z" fill="$_shade" '
      'stroke="$_outline" stroke-width="2"/>'
      '<circle cx="60" cy="94" r="5.5" fill="$_sun" stroke="$_outline" '
      'stroke-width="1.5"/>'
      '<path d="M60 97 V92 M60 93 q-3 -3 -5 -1 M60 92 q3 -3 5 -1" '
      'stroke="#173F35" stroke-width="1.2" fill="none"/>'
      '<ellipse cx="41" cy="76" rx="5.5" ry="3" fill="$_blush" opacity="0.8"/>'
      '<ellipse cx="79" cy="76" rx="5.5" ry="3" fill="$_blush" opacity="0.8"/>';

  static const eyesOpen =
      '<ellipse cx="48" cy="67" rx="3.3" ry="4.2" fill="$_ink"/>'
      '<ellipse cx="72" cy="67" rx="3.3" ry="4.2" fill="$_ink"/>'
      '<circle cx="49" cy="65.5" r="1" fill="#FFFFFF"/>'
      '<circle cx="73" cy="65.5" r="1" fill="#FFFFFF"/>';

  static const eyesHappy =
      '<path d="M44 68 q4 -5 8 0 M68 68 q4 -5 8 0" stroke="$_ink" '
      'stroke-width="2.6" fill="none" stroke-linecap="round"/>';

  static const mouthSmile =
      '<path d="M55 76 Q60 81 65 76" stroke="$_ink" stroke-width="2.2" '
      'fill="none" stroke-linecap="round"/>';

  static const mouthOpen =
      '<path d="M54 75 Q60 85 66 75Z" fill="#D9655A" stroke="$_ink" '
      'stroke-width="1.6" stroke-linejoin="round"/>';

  static const armDown =
      '<ellipse cx="91" cy="92" rx="6.5" ry="9.5" transform="rotate(-20 91 92)" '
      'fill="$_cream" stroke="$_outline" stroke-width="2"/>';

  static const armRaised =
      '<ellipse cx="94" cy="72" rx="6.5" ry="9.5" transform="rotate(-30 94 72)" '
      'fill="$_cream" stroke="$_outline" stroke-width="2"/>';

  static const sprout =
      '<path d="M60 42 V30" stroke="$_shade" stroke-width="3" '
      'stroke-linecap="round"/>'
      '<path d="M60 33 C51 21 38 23 36 31 C45 38 55 37 60 33Z" fill="$_light" '
      'stroke="$_outline" stroke-width="1.6"/>'
      '<path d="M60 31 C65 15 84 12 88 22 C80 33 67 36 60 31Z" fill="$_shade" '
      'stroke="$_outline" stroke-width="1.6"/>';

  static const sparkles =
      '<path d="M20 30 l3 7 7 3 -7 3 -3 7 -3 -7 -7 -3 7 -3z" fill="$_sun"/>'
      '<path d="M100 22 l2 5 5 2 -5 2 -2 5 -2 -5 -5 -2 5 -2z" fill="$_sun"/>'
      '<circle cx="104" cy="52" r="3" fill="$_light"/>';
}
