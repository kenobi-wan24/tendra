import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tendra/data/repositories/auth_repository.dart';
import 'package:tendra/routing/routes.dart';
import 'package:tendra/ui/availability/widgets/availability_screen.dart';
import 'package:tendra/ui/core/themes/tendra_motion.dart';
import 'package:tendra/ui/dev/widgets/component_gallery_screen.dart';
import 'package:tendra/ui/auth/widgets/forgot_password_screen.dart';
import 'package:tendra/ui/auth/widgets/sign_in_screen.dart';
import 'package:tendra/ui/auth/widgets/sign_up_screen.dart';
import 'package:tendra/ui/auth/widgets/welcome_screen.dart';
import 'package:tendra/ui/exams/widgets/exam_form_screen.dart';
import 'package:tendra/ui/exams/widgets/exams_screen.dart';
import 'package:tendra/ui/home/widgets/home_screen.dart';
import 'package:tendra/ui/onboarding/widgets/onboarding_screen.dart';
import 'package:tendra/ui/plan/widgets/generate_plan_screen.dart';
import 'package:tendra/ui/plan/widgets/plan_screen.dart';
import 'package:tendra/ui/profile/widgets/profile_screen.dart';
import 'package:tendra/ui/progress/widgets/progress_screen.dart';
import 'package:tendra/ui/recovery/widgets/recovery_screen.dart';
import 'package:tendra/ui/session/widgets/focus_session_screen.dart';
import 'package:tendra/ui/shell/widgets/app_shell.dart';
import 'package:tendra/ui/shell/widgets/tab_fade_container.dart';
import 'package:tendra/ui/topics/widgets/topic_form_screen.dart';
import 'package:tendra/ui/topics/widgets/topics_screen.dart';

/// Navigator for full-screen pages that cover the bottom navigation bar.
final _rootNavigatorKey = GlobalKey<NavigatorState>();

/// Provides the app's router.
///
/// Sign-in guard: a signed-out student can only see Welcome, onboarding,
/// Sign in, Sign up and Forgot password; a signed-in student is sent away
/// from those pages to Home.
/// The router re-checks this every time the sign-in state changes.
final routerProvider = Provider<GoRouter>((ref) {
  final auth = ref.watch(authRepositoryProvider);
  final authChanges = _StreamListenable(auth.userChanges());

  final router = GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: Routes.home,
    refreshListenable: authChanges,
    redirect: (context, state) {
      final signedIn = auth.currentUser != null;
      final onSignedOutPage = Routes.signedOutPages.contains(
        state.matchedLocation,
      );
      if (!signedIn && !onSignedOutPage) return Routes.welcome;
      if (signedIn && onSignedOutPage) return Routes.home;
      return null; // stay where you are
    },
    routes: [
      // Signed-out screens move with a gentle "fade through", and the
      // Tendra emblem flies between them (see tendraPageTransition).
      GoRoute(
        path: Routes.welcome,
        pageBuilder: (context, state) =>
            _signedOutPage(state, const WelcomeScreen()),
      ),
      GoRoute(
        path: Routes.onboarding,
        pageBuilder: (context, state) =>
            _signedOutPage(state, const OnboardingScreen()),
      ),
      GoRoute(
        path: Routes.signIn,
        pageBuilder: (context, state) =>
            _signedOutPage(state, const SignInScreen()),
      ),
      GoRoute(
        path: Routes.signUp,
        pageBuilder: (context, state) =>
            _signedOutPage(state, const SignUpScreen()),
      ),
      GoRoute(
        path: Routes.forgotPassword,
        // The email typed on Sign in arrives in memory (`extra`), never in
        // the address.
        pageBuilder: (context, state) {
          final extra = state.extra;
          return _signedOutPage(
            state,
            ForgotPasswordScreen(initialEmail: extra is String ? extra : null),
          );
        },
      ),

      // One branch per bottom-nav tab. The order must match AppShell's tabs.
      StatefulShellRoute(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        // Switching tabs: the new tab fades in (TabFadeContainer).
        navigatorContainerBuilder: (context, navigationShell, children) =>
            TabFadeContainer(
              currentIndex: navigationShell.currentIndex,
              children: children,
            ),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.home,
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              // "Your plan" (S10): the schedule by day or week. The exam
              // list moved to Routes.exams (owner decision, 8 Dec 2026).
              GoRoute(
                path: Routes.plan,
                builder: (context, state) => const PlanScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.progress,
                builder: (context, state) => const ProgressScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.profile,
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),

      // Full-screen pages (no bottom navigation), as in Figma S14–S17.
      GoRoute(
        path: Routes.availability,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const AvailabilityScreen(),
      ),
      GoRoute(
        path: Routes.generatePlan,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const GeneratePlanScreen(),
      ),
      GoRoute(
        path: '/session/:sessionId',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) =>
            FocusSessionScreen(sessionId: state.pathParameters['sessionId']!),
      ),
      GoRoute(
        path: Routes.recovery,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const RecoveryScreen(),
      ),
      GoRoute(
        path: Routes.exams,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const Scaffold(body: ExamsScreen()),
      ),
      GoRoute(
        path: Routes.newExam,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const ExamFormScreen(),
      ),
      GoRoute(
        path: '/exams/:examId/topics',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) =>
            TopicsScreen(examId: state.pathParameters['examId']!),
        routes: [
          GoRoute(
            path: 'new',
            parentNavigatorKey: _rootNavigatorKey,
            builder: (context, state) =>
                TopicFormScreen(examId: state.pathParameters['examId']!),
          ),
          GoRoute(
            path: ':topicId/edit',
            parentNavigatorKey: _rootNavigatorKey,
            builder: (context, state) => TopicFormScreen(
              examId: state.pathParameters['examId']!,
              topicId: state.pathParameters['topicId'],
            ),
          ),
        ],
      ),

      // Component gallery: only exists in debug builds, never in a release.
      if (kDebugMode)
        GoRoute(
          path: Routes.componentGallery,
          parentNavigatorKey: _rootNavigatorKey,
          builder: (context, state) => const ComponentGalleryScreen(),
        ),
    ],
  );

  ref.onDispose(() {
    router.dispose();
    authChanges.dispose();
  });
  return router;
});

/// A page for the signed-out screens, using Tendra's fade-through.
CustomTransitionPage<void> _signedOutPage(GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: TendraMotion.page,
    reverseTransitionDuration: TendraMotion.pageReverse,
    transitionsBuilder: tendraPageTransition,
  );
}

/// Lets GoRouter listen to a Stream (here: sign-in changes).
class _StreamListenable extends ChangeNotifier {
  _StreamListenable(Stream<Object?> stream) {
    _subscription = stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<Object?> _subscription;

  @override
  void dispose() {
    unawaited(_subscription.cancel());
    super.dispose();
  }
}
