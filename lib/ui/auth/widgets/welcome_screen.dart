import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:tendra/routing/routes.dart';
import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_motion.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';
import 'package:tendra/ui/core/themes/tendra_tokens.dart';
import 'package:tendra/ui/core/ui/tendra_button.dart';
import 'package:tendra/ui/core/ui/tendra_emblem.dart';
import 'package:tendra/ui/core/ui/tendra_reveal.dart';
import 'package:tendra/ui/core/ui/tendra_wordmark.dart';

/// Welcome screen (Figma AUTH-01): the first screen a signed-out student
/// sees.
///
/// Layout, top to bottom: wordmark, the sprout emblem, an overline, the
/// two-tone serif tagline, one sentence, then "Get started" (onboarding,
/// then Sign up) and "I already have an account" (Sign in).
///
/// Entrance: the wordmark settles in, the mint circle grows, the sprout
/// rises from its base and sways once, then the words and buttons arrive
/// one after another. With "reduce motion" on, everything is simply there.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
    with SingleTickerProviderStateMixin {
  late final _entrance = AnimationController(
    vsync: this,
    duration: TendraMotion.welcomeEntrance,
  );

  /// The sprout's own part of the entrance.
  late final _sprout = CurvedAnimation(
    parent: _entrance,
    curve: const Interval(0.15, 1),
  );

  var _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) _started = startEntrance(context, _entrance);
  }

  @override
  void dispose() {
    _sprout.dispose();
    _entrance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final emblemSize = math.min(
      168.0,
      MediaQuery.sizeOf(context).width * 0.44,
    );

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // Fills the screen so the buttons sit at the bottom, and scrolls
            // when the text is too tall (large system text, small phones).
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  TendraSpace.page,
                  TendraSpace.s16,
                  TendraSpace.page,
                  TendraSpace.s16,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TendraReveal(
                      animation: _entrance,
                      end: 0.3,
                      offset: const Offset(0, -8),
                      child: const Align(
                        alignment: Alignment.centerLeft,
                        child: TendraWordmark(),
                      ),
                    ),
                    const Spacer(),
                    const SizedBox(height: TendraSpace.s32),
                    TendraReveal(
                      animation: _entrance,
                      begin: 0.02,
                      end: 0.42,
                      offset: Offset.zero,
                      scaleFrom: 0.82,
                      child: Center(
                        child: Hero(
                          tag: TendraEmblem.heroTag,
                          child: TendraEmblem(
                            size: emblemSize,
                            growth: _sprout,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: TendraSpace.s32),
                    const Spacer(),
                    TendraReveal(
                      animation: _entrance,
                      begin: 0.38,
                      end: 0.7,
                      child: const Text(
                        'ADAPTIVE STUDY PLANNING',
                        style: TendraText.overline,
                      ),
                    ),
                    const SizedBox(height: TendraSpace.s12),
                    TendraReveal(
                      animation: _entrance,
                      begin: 0.44,
                      end: 0.78,
                      offset: const Offset(0, 20),
                      child: const _Tagline(),
                    ),
                    const SizedBox(height: TendraSpace.s16),
                    TendraReveal(
                      animation: _entrance,
                      begin: 0.52,
                      end: 0.86,
                      child: const Text(
                        'Tendra shapes your study plan around your time, '
                        'your exams, and the way you learn.',
                        style: TendraText.body,
                      ),
                    ),
                    const SizedBox(height: TendraSpace.s32),
                    TendraReveal(
                      animation: _entrance,
                      begin: 0.6,
                      end: 0.94,
                      child: TendraPrimaryButton(
                        label: 'Get started',
                        icon: Icons.arrow_forward,
                        onPressed: () => context.push(Routes.onboarding),
                      ),
                    ),
                    const SizedBox(height: TendraSpace.s8),
                    TendraReveal(
                      animation: _entrance,
                      begin: 0.66,
                      end: 1,
                      child: Center(
                        child: TendraQuietButton(
                          label: 'I already have an account',
                          underline: false,
                          onPressed: () => context.push(Routes.signIn),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Grow at your / *own pace.*" The second line is italic and bark-brown.
/// The line break is fixed so the tagline never wraps with one word alone.
class _Tagline extends StatelessWidget {
  const _Tagline();

  static final _style = TendraText.headline.copyWith(
    fontSize: 44,
    height: 50 / 44,
    letterSpacing: -0.66,
  );

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Text.rich(
        TextSpan(
          text: 'Grow at your\n',
          children: [
            TextSpan(
              text: 'own pace.',
              style: _style.copyWith(
                fontStyle: FontStyle.italic,
                color: TendraColors.bark,
              ),
            ),
          ],
        ),
        style: _style,
      ),
    );
  }
}
