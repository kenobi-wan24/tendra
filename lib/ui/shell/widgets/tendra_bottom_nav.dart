import 'package:flutter/material.dart';

import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_motion.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';
import 'package:tendra/ui/core/themes/tendra_tokens.dart';
import 'package:tendra/ui/core/ui/tendra_icon.dart';
import 'package:tendra/ui/core/ui/tendra_squish.dart';

/// One destination in the bottom navigation bar.
class TendraNavItem {
  const TendraNavItem({required this.label, required this.iconAsset});

  final String label;

  /// One of the [TendraIcons] paths.
  final String iconAsset;
}

/// Tendra's bottom navigation bar (Figma: "Tendra 2 / Bottom nav"):
///
///   Home   Plan   [ + ]   Progress   Profile
///
/// The four tabs switch screens. The active tab gets a small sunlight dot
/// and a bold label. The square "+" in the centre is NOT a tab; it calls
/// [onCreate], which opens the quick-create sheet.
///
/// Owner decision, 8 Dec 2026: Quick Create moves from the right end (D1)
/// to the centre of the bar.
class TendraBottomNav extends StatelessWidget {
  const TendraBottomNav({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTabSelected,
    required this.onCreate,
  }) : assert(items.length == 4, 'Tendra uses exactly four tabs plus Create');

  final List<TendraNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTabSelected;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: TendraColors.surface,
      // A hairline along the top instead of a shadow.
      shape: const Border(top: BorderSide(color: TendraColors.line)),
      child: SafeArea(
        top: false,
        // The bar has a fixed height, so very large system text is capped
        // here to keep the labels inside it.
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.3,
          child: SizedBox(
            height: TendraSize.navHeight,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 18),
              child: Row(
                children: [
                  for (var index = 0; index < items.length; index++) ...[
                    // Create sits between the second and third tabs.
                    if (index == items.length ~/ 2)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: _CreateButton(onTap: onCreate),
                      ),
                    Expanded(
                      child: _NavTab(
                        item: items[index],
                        selected: index == currentIndex,
                        onTap: () => onTabSelected(index),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavTab extends StatelessWidget {
  const _NavTab({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final TendraNavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? TendraColors.forest : TendraColors.muted;
    final reduced = TendraMotion.reduced(context);
    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(TendraRadius.input),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // The sunlight dot. It keeps its space when hidden so the icons
            // of all four tabs stay level.
            AnimatedScale(
              scale: selected ? 1 : 0,
              duration: reduced ? Duration.zero : TendraMotion.leaf,
              curve: TendraMotion.pop,
              child: Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(
                  color: TendraColors.sunlight,
                  shape: BoxShape.circle,
                ),
              ),
            ),
            const SizedBox(height: 3),
            // The icon pops when its tab is chosen.
            TweenAnimationBuilder<double>(
              key: ValueKey(selected),
              tween: Tween(begin: selected && !reduced ? 0.7 : 1, end: 1),
              duration: TendraMotion.leaf,
              curve: TendraMotion.pop,
              builder: (context, scale, child) =>
                  Transform.scale(scale: scale, child: child),
              child: TendraIcon(item.iconAsset, color: color),
            ),
            const SizedBox(height: 3),
            ExcludeSemantics(
              child: Text(
                item.label,
                maxLines: 1,
                style: TendraText.navLabel.copyWith(
                  color: color,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The square Quick Create button in the centre of the bar.
class _CreateButton extends StatelessWidget {
  const _CreateButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
    );
    // The tooltip also gives screen readers the name "Create".
    return Tooltip(
      message: 'Create',
      child: TendraSquish(
        pressedScale: 0.9,
        child: Material(
          color: Theme.of(context).colorScheme.primary,
          shape: shape,
          child: InkWell(
            customBorder: shape,
            onTap: onTap,
            child: const SizedBox(
              width: 56,
              height: 56,
              child: Center(
                child: TendraIcon(
                  TendraIcons.plus,
                  color: TendraColors.onDark,
                  size: 26,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
