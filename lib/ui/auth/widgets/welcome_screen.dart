import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:tendra/routing/routes.dart';
import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';
import 'package:tendra/ui/core/ui/tendra_button.dart';
import 'package:tendra/ui/core/ui/tendra_wordmark.dart';

/// Welcome screen (Figma S01): first screen a signed-out student sees.
///
/// Onboarding (S02–S04) is not built yet, so "Get started" opens Sign Up.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const TendraWordmark(),
              const Spacer(),
              Center(
                child: Container(
                  width: 168,
                  height: 168,
                  decoration: const BoxDecoration(
                    color: TendraColors.mint,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.spa_outlined,
                    size: 72,
                    color: TendraColors.forest,
                  ),
                ),
              ),
              const Spacer(),
              const Text('ADAPTIVE STUDY PLANNING', style: TendraText.eyebrow),
              const SizedBox(height: 10),
              Text.rich(
                TextSpan(
                  text: 'Grow at your\n',
                  children: [
                    TextSpan(
                      text: 'own pace.',
                      style: TendraText.display.copyWith(
                        fontStyle: FontStyle.italic,
                        color: TendraColors.bark,
                      ),
                    ),
                  ],
                ),
                style: TendraText.display.copyWith(fontSize: 40),
              ),
              const SizedBox(height: 14),
              Text(
                'TENDRA shapes your study plan around your time, your exams, '
                'and the way you learn.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 28),
              TendraPrimaryButton(
                label: 'Get started',
                icon: Icons.arrow_forward,
                onPressed: () => context.push(Routes.signUp),
              ),
              const SizedBox(height: 6),
              Center(
                child: TextButton(
                  onPressed: () => context.push(Routes.signIn),
                  child: const Text(
                    'I already have an account',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: TendraColors.forest,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
