import 'package:flutter/material.dart';

import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';
import 'package:tendra/ui/core/themes/tendra_tokens.dart';
import 'package:tendra/ui/core/ui/tendra_squish.dart';

final _shape = RoundedRectangleBorder(
  borderRadius: BorderRadius.circular(TendraRadius.button),
);

/// The primary button on a forest surface: paper fill, forest words.
///
/// It is still the screen's one primary action; only its colours flip so
/// it stays visible on forest.
class TendraLightButton extends StatelessWidget {
  const TendraLightButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final button = FilledButton(
      onPressed: isLoading ? null : onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: TendraColors.onDark,
        foregroundColor: TendraColors.forest,
        disabledBackgroundColor: isLoading
            ? TendraColors.onDark
            : TendraColors.onDarkTrack,
        disabledForegroundColor: isLoading
            ? TendraColors.forest
            : TendraColors.onDarkMuted,
        minimumSize: const Size(0, TendraSize.buttonHeight),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        shape: _shape,
        textStyle: TendraText.button,
        elevation: 0,
      ),
      child: isLoading
          ? const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.4,
                color: TendraColors.forest,
              ),
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 20),
                  const SizedBox(width: 8),
                ],
                Flexible(child: Text(label, textAlign: TextAlign.center)),
              ],
            ),
    );
    return SizedBox(
      width: double.infinity,
      child: TendraSquish(
        enabled: onPressed != null && !isLoading,
        child: button,
      ),
    );
  }
}

/// A second action on a forest surface: a light outline.
class TendraLightOutlineButton extends StatelessWidget {
  const TendraLightOutlineButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final button = OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: TendraColors.onDark,
        disabledForegroundColor: TendraColors.onDarkMuted,
        side: const BorderSide(color: TendraColors.onDarkMuted, width: 1.5),
        minimumSize: const Size(0, TendraSize.buttonHeight),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        shape: _shape,
        textStyle: TendraText.button,
      ),
      child: Text(label, textAlign: TextAlign.center),
    );
    return SizedBox(
      width: double.infinity,
      child: TendraSquish(enabled: onPressed != null, child: button),
    );
  }
}
