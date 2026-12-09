import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tendra/app.dart';
import 'package:tendra/data/repositories/auth_repository.dart';
import 'package:tendra/data/repositories/availability_repository.dart';
import 'package:tendra/data/repositories/exam_repository.dart';
import 'package:tendra/data/repositories/preferences_repository.dart';
import 'package:tendra/data/repositories/recovery_repository.dart';
import 'package:tendra/data/repositories/session_repository.dart';
import 'package:tendra/data/repositories/topic_repository.dart';
import 'package:tendra/utils/clock.dart';
import 'package:tendra/utils/feature_flags.dart';

import '../fakes/fake_repositories.dart';

/// Fixed "now" for widget tests: Friday 4 Dec 2026, 9:00 AM.
final testNow = DateTime(2026, 12, 4, 9);

/// Starts the whole app on a phone-sized screen with in-memory repositories.
///
/// Pass `googleSignIn: true` to show the "Continue with Google" button.
Future<void> pumpTendraApp(
  WidgetTester tester, {
  required FakeAuthRepository auth,
  FakeExamRepository? exams,
  FakeTopicRepository? topics,
  FakeAvailabilityRepository? availability,
  FakeSessionRepository? sessions,
  FakePreferencesRepository? preferences,
  FakeRecoveryRepository? recoveries,
  DateTime Function()? clock,
  bool googleSignIn = false,
}) async {
  // A phone-sized screen, close to the Figma frames (402 x 874).
  tester.view.physicalSize = const Size(402 * 3, 874 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        // Pass [clock] to move time forward in a test (the focus timer).
        clockProvider.overrideWithValue(clock ?? () => testNow),
        googleSignInEnabledProvider.overrideWithValue(googleSignIn),
        authRepositoryProvider.overrideWithValue(auth),
        examRepositoryProvider.overrideWithValue(exams ?? FakeExamRepository()),
        topicRepositoryProvider.overrideWithValue(
          topics ?? FakeTopicRepository(),
        ),
        availabilityRepositoryProvider.overrideWithValue(
          availability ?? FakeAvailabilityRepository(),
        ),
        sessionRepositoryProvider.overrideWithValue(
          sessions ?? FakeSessionRepository(),
        ),
        preferencesRepositoryProvider.overrideWithValue(
          preferences ?? FakePreferencesRepository(),
        ),
        recoveryRepositoryProvider.overrideWithValue(
          recoveries ?? FakeRecoveryRepository(sessions: sessions),
        ),
      ],
      child: const TendraApp(),
    ),
  );
  await tester.pumpAndSettle();
}

/// Scrolls a widget into view, taps it, and waits for the screen to settle.
///
/// The test font is wider than the real fonts, so a button near the bottom
/// of a form can start below the edge of the test screen.
Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// The text currently typed in the form field at [index] (0 is the first).
String fieldText(WidgetTester tester, int index) {
  final field = tester.widget<EditableText>(
    find.byType(EditableText).at(index),
  );
  return field.controller.text;
}
