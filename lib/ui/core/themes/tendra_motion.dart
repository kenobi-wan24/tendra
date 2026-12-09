import 'package:flutter/material.dart';

/// Tendra's motion tokens. Every animated screen uses these, so timing and
/// easing feel the same everywhere.
///
/// House rules:
/// - Motion explains where things come from. It never carries meaning that
///   the words do not already say.
/// - When the phone is set to reduce motion, everything appears at once
///   (see [TendraMotion.reduced]).
/// - No endless loops: every animation finishes and stops.
abstract final class TendraMotion {
  /// Welcome screen entrance, from first frame to the sprout settling.
  static const welcomeEntrance = Duration(milliseconds: 1500);

  /// Sign in, Sign up and Forgot password entrance.
  static const authEntrance = Duration(milliseconds: 750);

  /// Moving between signed-out screens.
  static const page = Duration(milliseconds: 420);
  static const pageReverse = Duration(milliseconds: 320);

  /// How things arrive: quick at first, then settling gently.
  static const Curve enter = Curves.easeOutCubic;

  // The four everyday durations (handoff §4).

  /// A press or a toggle.
  static const press = Duration(milliseconds: 120);

  /// A fade or a small change, such as switching tabs.
  static const fade = Duration(milliseconds: 200);

  /// A screen arriving.
  static const screen = Duration(milliseconds: 300);

  /// A leaf growing, or anything that pops into place.
  static const leaf = Duration(milliseconds: 450);

  /// A playful arrival: a small overshoot, then it settles (owner request,
  /// 10 Dec 2026: "animations like in Duolingo"). Used for things that pop
  /// in or bounce back, never for whole screens.
  static const Curve pop = Curves.easeOutBack;

  /// Pip's idle loop (breathing, blinking). Widget tests switch it off
  /// (test/flutter_test_config.dart) so "wait until nothing moves" ends.
  static bool loopsEnabled = true;

  /// The startup animation over the first screen. Off in widget tests.
  static bool startupEnabled = true;

  /// True when the phone asks for less motion.
  static bool reduced(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context);
}

/// Starts an entrance [controller] once, or jumps it to the end when the
/// phone asks for less motion. Call it from `didChangeDependencies`.
///
/// Returns true so the caller can store "already started".
bool startEntrance(BuildContext context, AnimationController controller) {
  if (TendraMotion.reduced(context)) {
    controller.value = 1;
  } else {
    controller.forward();
  }
  return true;
}

/// Page transition for the signed-out screens: the old screen fades out,
/// then the new one fades in while rising a few pixels ("fade through").
///
/// Shared elements such as the Tendra emblem fly between screens on top of
/// this (Hero), which is what makes the move feel connected.
Widget tendraPageTransition(
  BuildContext context,
  Animation<double> animation,
  Animation<double> secondaryAnimation,
  Widget child,
) {
  if (TendraMotion.reduced(context)) return child;

  final fadeIn = CurvedAnimation(
    parent: animation,
    curve: const Interval(0.3, 1, curve: Curves.easeOut),
  );
  final rise = Tween<Offset>(
    begin: const Offset(0, 0.035),
    end: Offset.zero,
  ).animate(CurvedAnimation(parent: animation, curve: TendraMotion.enter));
  final fadeOut = Tween<double>(begin: 1, end: 0).animate(
    CurvedAnimation(
      parent: secondaryAnimation,
      curve: const Interval(0, 0.45, curve: Curves.easeIn),
    ),
  );

  return FadeTransition(
    opacity: fadeOut,
    child: FadeTransition(
      opacity: fadeIn,
      child: SlideTransition(position: rise, child: child),
    ),
  );
}

/// Uses [tendraPageTransition] for every screen pushed inside the app, so
/// all screens arrive the same way (set in the app theme).
class TendraPageTransitionsBuilder extends PageTransitionsBuilder {
  const TendraPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => tendraPageTransition(context, animation, secondaryAnimation, child);
}
