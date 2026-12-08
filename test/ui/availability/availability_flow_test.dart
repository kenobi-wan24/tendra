import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tendra/data/repositories/firestore_write.dart';
import 'package:tendra/domain/models/availability.dart';
import 'package:tendra/domain/models/topic.dart';

import '../../fakes/fake_repositories.dart';
import '../../helpers/pump_app.dart';

/// Study times (S17 extended for M15): the usual week plus date changes,
/// saved together only when the student presses "Save study times".
void main() {
  late FakeAvailabilityRepository availability;

  setUp(() => availability = FakeAvailabilityRepository());

  /// Home with an exam and a topic, then the "Study times" checklist row.
  Future<void> openStudyTimes(WidgetTester tester) async {
    await pumpTendraApp(
      tester,
      auth: FakeAuthRepository(user: testUser),
      exams: FakeExamRepository([biologyExam]),
      topics: FakeTopicRepository([
        Topic(
          id: 'cells',
          examId: biologyExam.id,
          name: 'Cells',
          estimatedMinutes: 90,
        ),
      ]),
      availability: availability,
    );
    await tapVisible(tester, find.text('Study times'));
    expect(find.text('STUDY TIMES'), findsOneWidget);
  }

  /// Opens [day]'s sheet and adds the default 4:00–6:00 PM time.
  Future<void> addDefaultTime(WidgetTester tester, String day) async {
    await tapVisible(tester, find.text(day));
    await tapVisible(tester, find.text('Add a study time'));
  }

  testWidgets('Home\'s next step opens Study times', (tester) async {
    await pumpTendraApp(
      tester,
      auth: FakeAuthRepository(user: testUser),
      exams: FakeExamRepository([biologyExam]),
      topics: FakeTopicRepository([
        Topic(
          id: 'cells',
          examId: biologyExam.id,
          name: 'Cells',
          estimatedMinutes: 90,
        ),
      ]),
      availability: availability,
    );
    await tapVisible(tester, find.text('Set study times'));
    expect(find.text('STUDY TIMES'), findsOneWidget);
  });

  testWidgets('starts empty, with nothing to save', (tester) async {
    await openStudyTimes(tester);

    expect(
      find.text('No study times yet. Tap a day to add one.'),
      findsOneWidget,
    );
    expect(find.text('Not available'), findsNWidgets(7));
    expect(find.text('No changes to save.'), findsOneWidget);
  });

  testWidgets('a day\'s times can be copied to other days and saved', (
    tester,
  ) async {
    await openStudyTimes(tester);

    await addDefaultTime(tester, 'Monday');
    expect(find.text('2 h on Mondays.'), findsOneWidget);
    await tapVisible(tester, find.text('Wed')); // also use on Wednesday
    await tapVisible(tester, find.text('Done'));

    // Daily minutes are calculated from the times (M15).
    expect(find.text('4 h a week, across 2 days.'), findsOneWidget);
    expect(find.text('4:00 PM–6:00 PM'), findsNWidgets(2));

    await tapVisible(tester, find.text('Save study times'));

    expect(availability.saves, 1); // one batch
    expect(availability.weekly.minutesOn(DateTime.monday), 120);
    expect(availability.weekly.minutesOn(DateTime.wednesday), 120);
    expect(availability.weekly.minutesOn(DateTime.tuesday), 0);

    // Back on Home, the checklist is ready and the next step is the plan.
    expect(find.text('4 h a week, across 2 days.'), findsOneWidget);
    expect(find.text('Ready to plan'), findsOneWidget);
  });

  testWidgets('a date change marks one date as a day off', (tester) async {
    await openStudyTimes(tester);

    await tapVisible(tester, find.text('Add a date change'));
    await tapVisible(tester, find.text('Choose a date'));
    await tester.tap(find.text('18')); // Friday 18 December 2026
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Done'));

    expect(find.text('Friday, 18 December'), findsOneWidget);
    expect(find.text('Day off'), findsOneWidget);

    await tapVisible(tester, find.text('Save study times'));
    expect(availability.exceptions.single.key, '2026-12-18');
    expect(availability.exceptions.single.isDayOff, isTrue);
  });

  testWidgets('a removed date change is deleted when saving', (tester) async {
    availability = FakeAvailabilityRepository(
      exceptions: [AvailabilityException(date: DateTime(2026, 12, 18))],
    );
    await openStudyTimes(tester);
    expect(find.text('Friday, 18 December'), findsOneWidget);

    await tapVisible(tester, find.byTooltip('Remove this date change'));
    expect(find.text('Friday, 18 December'), findsNothing);
    await tapVisible(tester, find.text('Save study times'));

    expect(availability.exceptions, isEmpty);
  });

  testWidgets('leaving with unsaved changes asks first', (tester) async {
    await openStudyTimes(tester);
    await addDefaultTime(tester, 'Monday');
    await tapVisible(tester, find.text('Done'));

    await tapVisible(tester, find.byTooltip('Back'));
    expect(find.text('Leave without saving?'), findsOneWidget);

    await tapVisible(tester, find.text('Keep editing'));
    expect(find.text('2 h a week, across 1 day.'), findsOneWidget);

    await tapVisible(tester, find.byTooltip('Back'));
    await tapVisible(tester, find.text('Leave'));
    expect(find.text('Tell Tendra when you can study'), findsOneWidget);
    expect(availability.saves, 0); // nothing was saved
  });

  testWidgets('a failed save keeps the draft and explains why', (
    tester,
  ) async {
    await openStudyTimes(tester);
    await addDefaultTime(tester, 'Monday');
    await tapVisible(tester, find.text('Done'));

    availability.nextError = const DataException(
      'Could not save your study times. Try again.',
    );
    await tapVisible(tester, find.text('Save study times'));

    expect(
      find.text('Could not save your study times. Try again.'),
      findsOneWidget,
    );
    expect(find.text('2 h a week, across 1 day.'), findsOneWidget);
  });

  testWidgets('a day can be cleared again', (tester) async {
    availability = FakeAvailabilityRepository(
      weekly: WeeklyAvailability({
        DateTime.monday: [const TimeWindow.hm(16, 0, 18, 0)],
      }),
    );
    await openStudyTimes(tester);

    await tapVisible(tester, find.text('Monday'));
    await tapVisible(tester, find.byTooltip('Remove this study time'));
    expect(find.text('Not available on Mondays.'), findsOneWidget);
    await tapVisible(tester, find.text('Done'));

    expect(
      find.text('No study times yet. Tap a day to add one.'),
      findsOneWidget,
    );
  });
}
