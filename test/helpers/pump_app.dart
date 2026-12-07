import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tendra/app.dart';
import 'package:tendra/data/repositories/auth_repository.dart';
import 'package:tendra/data/repositories/exam_repository.dart';
import 'package:tendra/data/repositories/topic_repository.dart';
import 'package:tendra/utils/clock.dart';

import '../fakes/fake_repositories.dart';

/// Fixed "now" for widget tests: Friday 4 Dec 2026, 9:00 AM.
final testNow = DateTime(2026, 12, 4, 9);

/// Starts the whole app on a phone-sized screen with in-memory repositories.
Future<void> pumpTendraApp(
  WidgetTester tester, {
  required FakeAuthRepository auth,
  FakeExamRepository? exams,
  FakeTopicRepository? topics,
}) async {
  // A phone-sized screen, close to the Figma frames (402 x 874).
  tester.view.physicalSize = const Size(402 * 3, 874 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        clockProvider.overrideWithValue(() => testNow),
        authRepositoryProvider.overrideWithValue(auth),
        examRepositoryProvider.overrideWithValue(exams ?? FakeExamRepository()),
        topicRepositoryProvider.overrideWithValue(
          topics ?? FakeTopicRepository(),
        ),
      ],
      child: const TendraApp(),
    ),
  );
  await tester.pumpAndSettle();
}
