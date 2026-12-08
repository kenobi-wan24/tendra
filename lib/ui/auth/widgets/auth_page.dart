import 'package:flutter/material.dart';

import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_motion.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';
import 'package:tendra/ui/core/themes/tendra_tokens.dart';
import 'package:tendra/ui/core/ui/screen_header.dart';
import 'package:tendra/ui/core/ui/tendra_emblem.dart';
import 'package:tendra/ui/core/ui/tendra_reveal.dart';

/// The page layout shared by Sign in, Sign up and Forgot password. It uses
/// the same pieces as Welcome so the screens feel like one flow:
///
///   (back)
///              (emblem)          ← flies in from Welcome
///          Serif title *accent*
///             One sentence
///   ...the form...
///                      (empty space)
///   footer link, kept at the bottom
///
/// The header, then the form, then the footer arrive one after another.
/// On a short screen, or when the keyboard is open, the whole page scrolls
/// and the footer simply follows the form.
class AuthPage extends StatefulWidget {
  const AuthPage({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onBack,
    required this.children,
    this.titleAccent,
    this.eyebrow,
    this.footer,
  });

  /// Optional small uppercase line above the title.
  final String? eyebrow;

  /// Upright part of the title, e.g. "Welcome".
  final String title;

  /// Optional last word(s) of the title in italic bark, e.g. "back". The
  /// page puts one space between [title] and this.
  final String? titleAccent;

  final String subtitle;
  final VoidCallback onBack;

  /// The form: fields, the error box and the buttons.
  final List<Widget> children;

  /// Optional link at the bottom, e.g. "New to Tendra? Create an account".
  final Widget? footer;

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage>
    with SingleTickerProviderStateMixin {
  late final _entrance = AnimationController(
    vsync: this,
    duration: TendraMotion.authEntrance,
  );
  var _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) _started = startEntrance(context, _entrance);
  }

  @override
  void dispose() {
    _entrance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final footer = widget.footer;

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
                        onPressed: widget.onBack,
                      ),
                    ),
                    const SizedBox(height: TendraSpace.s8),
                    // Not part of the entrance: coming from Welcome or
                    // another auth screen, the emblem flies here itself.
                    const Center(
                      child: Hero(
                        tag: TendraEmblem.heroTag,
                        child: TendraEmblem(size: 76),
                      ),
                    ),
                    const SizedBox(height: TendraSpace.s24),
                    TendraReveal(
                      animation: _entrance,
                      begin: 0.05,
                      end: 0.6,
                      child: _Heading(
                        eyebrow: widget.eyebrow,
                        title: widget.title,
                        titleAccent: widget.titleAccent,
                        subtitle: widget.subtitle,
                      ),
                    ),
                    const SizedBox(height: TendraSpace.s32),
                    TendraReveal(
                      animation: _entrance,
                      begin: 0.2,
                      end: 0.85,
                      offset: const Offset(0, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: widget.children,
                      ),
                    ),
                    if (footer != null) ...[
                      const Spacer(),
                      const SizedBox(height: TendraSpace.s24),
                      TendraReveal(
                        animation: _entrance,
                        begin: 0.45,
                        end: 1,
                        offset: const Offset(0, 8),
                        child: footer,
                      ),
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

class _Heading extends StatelessWidget {
  const _Heading({
    required this.eyebrow,
    required this.title,
    required this.titleAccent,
    required this.subtitle,
  });

  final String? eyebrow;
  final String title;
  final String? titleAccent;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final accent = titleAccent;
    final overline = eyebrow;
    return Column(
      children: [
        if (overline != null) ...[
          Text(
            overline,
            style: TendraText.overline,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: TendraSpace.s8),
        ],
        Semantics(
          header: true,
          child: Text.rich(
            TextSpan(
              text: title,
              children: [
                if (accent != null)
                  TextSpan(
                    text: ' $accent',
                    style: const TextStyle(
                      fontStyle: FontStyle.italic,
                      color: TendraColors.bark,
                    ),
                  ),
              ],
            ),
            style: TendraText.headline,
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: TendraSpace.s8),
        Text(subtitle, style: TendraText.body, textAlign: TextAlign.center),
      ],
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
