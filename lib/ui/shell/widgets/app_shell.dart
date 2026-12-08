import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:tendra/ui/core/ui/tendra_icon.dart';
import 'package:tendra/ui/shell/widgets/quick_create_sheet.dart';
import 'package:tendra/ui/shell/widgets/tendra_bottom_nav.dart';

/// The main app frame: the current tab's screen plus the bottom navigation.
///
/// GoRouter's [StatefulNavigationShell] keeps each tab's navigation history,
/// so leaving Plan and coming back returns you to where you were.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  // The order must match the branches in routing/router.dart.
  static const _tabs = [
    TendraNavItem(label: 'Home', iconAsset: TendraIcons.home),
    TendraNavItem(label: 'Plan', iconAsset: TendraIcons.calendar),
    TendraNavItem(label: 'Progress', iconAsset: TendraIcons.leaf),
    TendraNavItem(label: 'Profile', iconAsset: TendraIcons.user),
  ];

  void _selectTab(int index) {
    navigationShell.goBranch(
      index,
      // Tapping the tab you're already on returns to that tab's first screen.
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: TendraBottomNav(
        items: _tabs,
        currentIndex: navigationShell.currentIndex,
        onTabSelected: _selectTab,
        onCreate: () => showQuickCreateSheet(context),
      ),
    );
  }
}
