import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:tendra/ui/shell/widgets/tendra_bottom_nav.dart';
import 'package:tendra/ui/shell/widgets/quick_create_sheet.dart';

/// The main app frame: the current tab's screen plus the bottom navigation.
///
/// GoRouter's [StatefulNavigationShell] keeps each tab's navigation history,
/// so leaving Plan and coming back returns you to where you were.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const _tabs = [
    TendraNavItem(label: 'Home', icon: Icons.home_outlined),
    TendraNavItem(label: 'Plan', icon: Icons.calendar_today_outlined),
    TendraNavItem(label: 'Progress', icon: Icons.spa_outlined),
    TendraNavItem(label: 'Profile', icon: Icons.person_outline),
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
      extendBody: true, // lets content scroll behind the floating nav bar
      bottomNavigationBar: TendraBottomNav(
        items: _tabs,
        currentIndex: navigationShell.currentIndex,
        onTabSelected: _selectTab,
        onCreate: () => showQuickCreateSheet(context),
      ),
    );
  }
}
