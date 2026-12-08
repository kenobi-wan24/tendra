import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:tendra/routing/routes.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';
import 'package:tendra/ui/core/themes/tendra_tokens.dart';
import 'package:tendra/ui/core/ui/pip_niche.dart';
import 'package:tendra/ui/core/ui/tendra_button.dart';

/// Welcome screen (Figma AUTH-01): the first screen a signed-out student
/// sees.
///
/// "Create account" opens the three onboarding pages first, then Sign up.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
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
                  TendraSpace.s24,
                  TendraSpace.page,
                  TendraSpace.s24,
                ),
                child: Column(
                  children: [
                    const Spacer(),
                    // House rule: Pip always stands in its window.
                    const PipNiche(),
                    const SizedBox(height: TendraSpace.s24),
                    Text(
                      'TENDRA',
                      style: TendraText.label.copyWith(letterSpacing: 2.6),
                    ),
                    const SizedBox(height: TendraSpace.s12),
                    Semantics(
                      header: true,
                      // The line break is fixed so the tagline never wraps
                      // with one word left alone on the second line.
                      child: Text(
                        'Grow at your\nown pace.',
                        textAlign: TextAlign.center,
                        style: TendraText.headline.copyWith(
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                    const SizedBox(height: TendraSpace.s12),
                    const Text(
                      'Missed a study session? Your plan can grow around it. '
                      'You do not have to start over.',
                      textAlign: TextAlign.center,
                      style: TendraText.body,
                    ),
                    const Spacer(),
                    const SizedBox(height: TendraSpace.s24),
                    TendraPrimaryButton(
                      label: 'Create account',
                      onPressed: () => context.push(Routes.onboarding),
                    ),
                    const SizedBox(height: TendraSpace.s8),
                    TendraQuietButton(
                      label: 'I already have an account',
                      onPressed: () => context.push(Routes.signIn),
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
