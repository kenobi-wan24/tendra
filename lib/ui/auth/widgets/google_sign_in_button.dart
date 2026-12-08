import 'package:flutter/material.dart';

import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';
import 'package:tendra/ui/core/themes/tendra_tokens.dart';

/// "Continue with Google" (Figma "Button/Continue with Google").
///
/// A surface-coloured button with a hairline, so it never competes with the
/// screen's one primary button. Pass `onPressed: null` to disable it; it
/// then fades to 40%.
///
/// The "G" mark is the placeholder drawn in Figma. Before a public release
/// it must be replaced with Google's official "G" asset, following Google's
/// sign-in branding guidelines.
class GoogleSignInButton extends StatelessWidget {
  const GoogleSignInButton({
    super.key,
    required this.onPressed,
    this.isLoading = false,
  });

  final VoidCallback? onPressed;

  /// True while Google's account chooser is open.
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !isLoading;

    return Opacity(
      opacity: enabled || isLoading ? 1 : 0.4,
      child: SizedBox(
        width: double.infinity,
        child: OutlinedButton(
          onPressed: enabled ? onPressed : null,
          style: OutlinedButton.styleFrom(
            backgroundColor: TendraColors.surface,
            foregroundColor: TendraColors.forest,
            disabledForegroundColor: TendraColors.forest,
            side: const BorderSide(color: TendraColors.line, width: 1.5),
            minimumSize: const Size(0, TendraSize.buttonHeight),
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(TendraRadius.button),
            ),
            textStyle: TendraText.button,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isLoading)
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.4,
                    color: TendraColors.forest,
                  ),
                )
              else
                const _GoogleMark(),
              const SizedBox(width: TendraSpace.s12),
              const Flexible(
                child: Text(
                  'Continue with Google',
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Placeholder "G" in a small circle, as drawn in Figma.
class _GoogleMark extends StatelessWidget {
  const _GoogleMark();

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: 20,
        height: 20,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: TendraColors.ivory,
          shape: BoxShape.circle,
          border: Border.all(color: TendraColors.line),
        ),
        // Fixed size: the letter must stay inside its 20 px circle.
        child: Text(
          'G',
          textScaler: TextScaler.noScaling,
          style: TendraText.caption.copyWith(height: 1),
        ),
      ),
    );
  }
}
