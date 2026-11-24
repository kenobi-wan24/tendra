import 'package:flutter/material.dart';

import 'package:tendra/ui/core/themes/tendra_colors.dart';

/// Full-width dark green pill button used for the main action on a screen
/// ("Save exam", "Generate my study plan", "Begin focus session").
///
/// Pass `onPressed: null` to show the disabled state.
/// Set `isLoading: true` while saving so the student can't tap twice.
class TendraPrimaryButton extends StatelessWidget {
  const TendraPrimaryButton({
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
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: FilledButton(
        onPressed: isLoading ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: TendraColors.forest,
          foregroundColor: TendraColors.surface,
          disabledBackgroundColor: TendraColors.forest.withValues(alpha: 0.4),
          disabledForegroundColor: TendraColors.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        child: isLoading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: TendraColors.surface,
                ),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(label),
                  if (icon != null) ...[
                    const SizedBox(width: 10),
                    Icon(icon, size: 18),
                  ],
                ],
              ),
      ),
    );
  }
}

/// Low-emphasis outlined button, e.g. "Sign out" or "I already have an account".
class TendraSecondaryButton extends StatelessWidget {
  const TendraSecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.foregroundColor = TendraColors.forest,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color foregroundColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: foregroundColor,
          side: const BorderSide(color: TendraColors.line),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
        child: Text(label),
      ),
    );
  }
}
