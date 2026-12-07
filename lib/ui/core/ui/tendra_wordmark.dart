import 'package:flutter/material.dart';

import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';

/// Leaf icon plus the spaced "TENDRA" wordmark, used at the top of screens.
class TendraWordmark extends StatelessWidget {
  const TendraWordmark({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.eco, color: TendraColors.forest, size: 22),
        const SizedBox(width: 8),
        Text(
          'TENDRA',
          style: TendraText.eyebrow.copyWith(
            color: TendraColors.forest,
            fontSize: 14,
            letterSpacing: 3,
          ),
        ),
      ],
    );
  }
}
