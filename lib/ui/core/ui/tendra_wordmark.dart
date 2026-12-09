import 'package:flutter/material.dart';

import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';
import 'package:tendra/ui/core/ui/pip.dart';

/// Tendra's wordmark (approved 10 Dec 2026): Pip's head, as on the app
/// icon, beside "Tendra" in DM Serif Display. Used at the top of Home.
class TendraWordmark extends StatelessWidget {
  const TendraWordmark({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Tendra',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(
            width: 30,
            height: 22,
            child: ClipRect(
              child: Align(
                alignment: Alignment.topCenter,
                heightFactor: 0.66,
                child: PipFigure(
                  width: 30,
                  action: PipAction.none,
                  idle: false,
                  showShadow: false,
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            'Tendra',
            style: TendraText.section.copyWith(
              fontSize: 22,
              color: TendraColors.forest,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}
