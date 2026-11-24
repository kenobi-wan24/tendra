import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tendra/routing/routes.dart';
import 'package:tendra/ui/home/widgets/home_screen.dart';
import 'package:tendra/ui/plan/widgets/plan_screen.dart';
import 'package:tendra/ui/profile/widgets/profile_screen.dart';
import 'package:tendra/ui/progress/widgets/progress_screen.dart';
import 'package:tendra/ui/shell/widgets/app_shell.dart';

/// Provides the app's router.
///
/// It is a Riverpod provider so that on Day 2 it can watch the sign-in state
/// and redirect signed-out students to the Welcome / Login flow.
final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: Routes.home,
    routes: [
      // One branch per bottom-nav tab. The order must match AppShell's tabs.
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(
              path: Routes.home,
              builder: (context, state) => const HomeScreen(),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: Routes.plan,
              builder: (context, state) => const PlanScreen(),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: Routes.progress,
              builder: (context, state) => const ProgressScreen(),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: Routes.profile,
              builder: (context, state) => const ProfileScreen(),
            ),
          ]),
        ],
      ),
    ],
  );
});
