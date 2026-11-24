import 'package:flutter/material.dart';

import 'package:tendra/ui/core/themes/tendra_colors.dart';

/// One destination in the bottom navigation bar.
class TendraNavItem {
  const TendraNavItem({required this.label, required this.icon});
  final String label;
  final IconData icon;
}

/// Tendra's bottom navigation bar, matching the Figma design:
///
///   Home   Plan   ( + )   Progress   Profile
///                 Create
///
/// The four tabs switch screens. The raised centre button is NOT a tab;
/// it calls [onCreate] (which opens the quick-create sheet).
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
    Widget tab(int index) => Expanded(
          child: _NavTab(
            item: items[index],
            selected: index == currentIndex,
            onTap: () => onTabSelected(index),
          ),
        );

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      child: SizedBox(
        height: 92,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.bottomCenter,
          children: [
            // The bar itself.
            Container(
              height: 76,
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
              decoration: BoxDecoration(
                color: TendraColors.surface,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: TendraColors.line),
                boxShadow: [
                  BoxShadow(
                    color: TendraColors.forest.withValues(alpha: 0.06),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  tab(0),
                  tab(1),
                  const Expanded(child: SizedBox()), // space for Create
                  tab(2),
                  tab(3),
                ],
              ),
            ),
            // Raised Create button.
            Positioned(
              top: 0,
              child: _CreateButton(onTap: onCreate),
            ),
          ],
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
    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.symmetric(horizontal: 2),
          decoration: BoxDecoration(
            color: selected ? TendraColors.mint : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(item.icon, size: 22, color: color),
              const SizedBox(height: 4),
              ExcludeSemantics(
                child: Text(
                  item.label,
                  style: TextStyle(
                    fontSize: 11,
                    color: color,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CreateButton extends StatelessWidget {
  const _CreateButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Create',
      // The whole button — circle and "Create" label — opens the sheet.
      // (Before, only the circle reacted, so tapping the label did nothing.)
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Material(
              color: TendraColors.forest,
              shape: const CircleBorder(
                side: BorderSide(color: TendraColors.ivory, width: 4),
              ),
              elevation: 3,
              shadowColor: TendraColors.forest.withValues(alpha: 0.3),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onTap,
                child: const SizedBox(
                  width: 60,
                  height: 60,
                  child: Icon(Icons.add, color: TendraColors.surface, size: 28),
                ),
              ),
            ),
            const SizedBox(height: 2),
            const ExcludeSemantics(
              child: Text(
                'Create',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: TendraColors.forest,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
