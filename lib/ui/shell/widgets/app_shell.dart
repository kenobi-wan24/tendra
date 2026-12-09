import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tendra/data/repositories/session_repository.dart';
import 'package:tendra/ui/core/ui/tendra_icon.dart';
import 'package:tendra/ui/session/view_models/focus_session_view_model.dart';
import 'package:tendra/ui/shell/widgets/quick_create_sheet.dart';
import 'package:tendra/ui/shell/widgets/tendra_bottom_nav.dart';

/// The main app frame: the current tab's screen plus the bottom navigation.
///
/// GoRouter's [StatefulNavigationShell] keeps each tab's navigation history,
/// so leaving Plan and coming back returns you to where you were.
///
/// When the sessions first load, the shell runs the interruption check once:
/// a session left running when the app closed becomes "interrupted" and
/// the student is asked what happened (M8).
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  // The order must match the branches in routing/router.dart.
  static const _tabs = [
    TendraNavItem(label: 'Home', iconAsset: TendraIcons.home),
    TendraNavItem(label: 'Plan', iconAsset: TendraIcons.calendar),
    TendraNavItem(label: 'Progress', iconAsset: TendraIcons.leaf),
    TendraNavItem(label: 'Profile', iconAsset: TendraIcons.user),
  ];

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  @override
  void initState() {
    super.initState();
    ref.listenManual(sessionsProvider, (_, next) {
      final sessions = next.value;
      if (sessions != null) {
        ref.read(interruptionCheckProvider.notifier).run(sessions);
      }
    }, fireImmediately: true);
  }

  void _selectTab(int index) {
    widget.navigationShell.goBranch(
      index,
      // Tapping the tab you're already on returns to that tab's first screen.
      initialLocation: index == widget.navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: widget.navigationShell,
      bottomNavigationBar: TendraBottomNav(
        items: AppShell._tabs,
        currentIndex: widget.navigationShell.currentIndex,
        onTabSelected: _selectTab,
        onCreate: () => showQuickCreateSheet(context),
      ),
    );
  }
}
