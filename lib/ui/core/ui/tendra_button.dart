import 'package:flutter/material.dart';

import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';
import 'package:tendra/ui/core/themes/tendra_tokens.dart';
import 'package:tendra/ui/core/ui/tendra_squish.dart';

// Tendra's three buttons (Figma: "Tendra 2 / Button").
//
//   Primary    filled, 52 high     the one main action on a screen
//   Secondary  outlined, 52 high   a second, less important action
//   Quiet      underlined text, 44 "keep" / "not now" choices
//
// House rule: only one Primary button per screen. Corners are 14, not pills.

final _buttonShape = RoundedRectangleBorder(
  borderRadius: BorderRadius.circular(TendraRadius.button),
);

/// The main action on a screen ("Save exam", "Start session").
///
/// Pass `onPressed: null` to show the disabled state.
/// Set `isLoading: true` while saving so the student can't tap twice. Give
/// `loadingLabel` ("Signing in") to keep words beside the spinner.
/// Set `expand: false` to make the button only as wide as its label.
class TendraPrimaryButton extends StatelessWidget {
  const TendraPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    this.loadingLabel,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;

  /// Words shown beside the spinner while loading, e.g. "Signing in".
  /// When null, the spinner replaces the label.
  final String? loadingLabel;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    // The accent colour the student picked (forest by default).
    final accent = Theme.of(context).colorScheme.primary;

    final button = FilledButton(
      onPressed: isLoading ? null : onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: accent,
        foregroundColor: TendraColors.onDark,
        // A loading button keeps its full colour (it is busy, not
        // unavailable). A disabled button fades.
        disabledBackgroundColor: isLoading
            ? accent
            : accent.withValues(alpha: 0.4),
        disabledForegroundColor: TendraColors.onDark,
        // A minimum, not a fixed height, so large system text still fits.
        minimumSize: const Size(0, TendraSize.buttonHeight),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        shape: _buttonShape,
        textStyle: TendraText.button,
        elevation: 0,
      ),
      child: isLoading
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.4,
                    color: TendraColors.onDark,
                  ),
                ),
                if (loadingLabel != null) ...[
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(loadingLabel!, textAlign: TextAlign.center),
                  ),
                ],
              ],
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(child: Text(label, textAlign: TextAlign.center)),
                if (icon != null) ...[
                  const SizedBox(width: 10),
                  Icon(icon, size: 18),
                ],
              ],
            ),
    );

    final squished = TendraSquish(
      enabled: onPressed != null && !isLoading,
      child: button,
    );
    return expand
        ? SizedBox(width: double.infinity, child: squished)
        : squished;
  }
}

/// A second, less important action ("Sign out", "I already have an account").
class TendraSecondaryButton extends StatelessWidget {
  const TendraSecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.foregroundColor = TendraColors.forest,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;

  /// Colour of the text and the outline.
  final Color foregroundColor;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final button = OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: foregroundColor,
        side: BorderSide(color: foregroundColor, width: 1.5),
        minimumSize: const Size(0, TendraSize.buttonHeight),
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
        shape: _buttonShape,
        textStyle: TendraText.button,
      ),
      child: Text(label, textAlign: TextAlign.center),
    );

    final squished = TendraSquish(enabled: onPressed != null, child: button);
    return expand
        ? SizedBox(width: double.infinity, child: squished)
        : squished;
  }
}

/// Underlined text for gentle choices such as "Keep my plan" or "Not now".
///
/// Set `underline: false` where the button already reads as a link from its
/// place, e.g. "I already have an account" under Welcome's main button.
class TendraQuietButton extends StatelessWidget {
  const TendraQuietButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.underline = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool underline;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: TendraColors.forest,
        minimumSize: const Size(
          TendraSize.minTouch,
          TendraSize.quietButtonHeight,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 4),
        shape: _buttonShape,
        textStyle: underline
            ? TendraText.button.copyWith(decoration: TextDecoration.underline)
            : TendraText.button,
      ),
      child: Text(label),
    );
  }
}
