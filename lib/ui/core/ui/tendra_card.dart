import 'package:flutter/material.dart';

import 'package:tendra/ui/core/themes/tendra_colors.dart';

/// Rounded card used across Tendra.
///
/// - Default: light surface card with a thin border (exam cards, tiles).
/// - `TendraCard.hero`: dark forest card (Today's focus, Next exam banner).
class TendraCard extends StatelessWidget {
  const TendraCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(18),
  }) : _dark = false;

  const TendraCard.hero({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(22),
  }) : _dark = true;

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final bool _dark;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(_dark ? 26 : 20);
    return Material(
      color: _dark ? TendraColors.forest : TendraColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: _dark
            ? BorderSide.none
            : const BorderSide(color: TendraColors.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}
