import 'package:flutter/material.dart';

import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';
import 'package:tendra/ui/core/themes/tendra_tokens.dart';

/// The header pattern used on most Tendra screens:
///
///   (back)  EYEBROW LABEL
///           Serif title                 (trailing action)
///
/// Example: eyebrow "YOUR PLAN", title "Exams", trailing "+" button.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({
    super.key,
    required this.eyebrow,
    required this.title,
    this.onBack,
    this.trailing,
  });

  final String eyebrow;
  final String title;

  /// Show a round back button when not null.
  final VoidCallback? onBack;

  /// Optional round action on the right (e.g. add, edit, theme).
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      child: Row(
        children: [
          if (onBack != null) ...[
            CircleIconButton(
              icon: Icons.chevron_left,
              tooltip: 'Back',
              onPressed: onBack!,
            ),
            const SizedBox(width: 14),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(eyebrow.toUpperCase(), style: TendraText.eyebrow),
                const SizedBox(height: 4),
                Text(title, style: TendraText.title),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Small round outlined icon button seen in headers (back, +, edit, palette).
class CircleIconButton extends StatelessWidget {
  const CircleIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    required this.tooltip,
  });

  final IconData icon;
  final VoidCallback onPressed;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: TendraColors.surface,
        shape: const CircleBorder(side: BorderSide(color: TendraColors.line)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          // 44 is the smallest comfortable touch target.
          child: SizedBox(
            width: TendraSize.minTouch,
            height: TendraSize.minTouch,
            child: Icon(icon, size: 24, color: TendraColors.forest),
          ),
        ),
      ),
    );
  }
}
