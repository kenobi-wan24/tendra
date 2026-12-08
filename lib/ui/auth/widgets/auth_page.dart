import 'package:flutter/material.dart';

import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';
import 'package:tendra/ui/core/themes/tendra_tokens.dart';
import 'package:tendra/ui/core/ui/screen_header.dart';

/// The page layout shared by Sign in, Sign up and Forgot password:
///
///   (back)
///   Serif title
///   One sentence
///   ...the form...
///                      (empty space)
///   footer link, kept at the bottom
///
/// On a short screen, or when the keyboard is open, the whole page scrolls
/// and the footer simply follows the form.
class AuthPage extends StatelessWidget {
  const AuthPage({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onBack,
    required this.children,
    this.footer,
  });

  final String title;
  final String subtitle;
  final VoidCallback onBack;

  /// The form: fields, the error box and the buttons.
  final List<Widget> children;

  /// Optional link at the bottom, e.g. "New to Tendra? Create an account".
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // Fills the screen when the content is short (so the footer can
            // sit at the bottom) and scrolls when the content is taller.
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  TendraSpace.page,
                  TendraSpace.s16,
                  TendraSpace.page,
                  TendraSpace.s24,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: CircleIconButton(
                        icon: Icons.chevron_left,
                        tooltip: 'Back',
                        onPressed: onBack,
                      ),
                    ),
                    const SizedBox(height: 28),
                    Semantics(
                      header: true,
                      child: Text(title, style: TendraText.headline),
                    ),
                    const SizedBox(height: TendraSpace.s8),
                    Text(subtitle, style: TendraText.body),
                    const SizedBox(height: TendraSpace.s32),
                    ...children,
                    if (footer != null) ...[
                      const Spacer(),
                      const SizedBox(height: TendraSpace.s24),
                      footer!,
                    ],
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

/// A question plus a link on one line, e.g.
/// "New to Tendra? **Create an account**". The whole line is one button.
class AuthFooterLink extends StatelessWidget {
  const AuthFooterLink({
    super.key,
    required this.question,
    required this.linkLabel,
    required this.onPressed,
  });

  final String question;
  final String linkLabel;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          minimumSize: const Size(TendraSize.minTouch, TendraSize.minTouch),
        ),
        child: Text.rich(
          TextSpan(
            text: '$question ',
            style: TendraText.bodyS,
            children: [
              TextSpan(
                text: linkLabel,
                style: TendraText.label.copyWith(
                  color: TendraColors.forest,
                  decoration: TextDecoration.underline,
                ),
              ),
            ],
          ),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
