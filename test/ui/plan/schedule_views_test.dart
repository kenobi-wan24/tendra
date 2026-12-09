import 'package:flutter_test/flutter_test.dart';
import 'package:tendra/domain/models/availability.dart';
import 'package:tendra/domain/models/study_session.dart';
import 'package:tendra/domain/models/topic.dart';

import '../../fakes/fake_repositories.dart';
import '../../helpers/pump_app.dart';

/// Schedule views (MVP step 6): Today's focus on Home, the Plan tab's day
/// and week views, and session details. "Now" is Friday 4 December 2026,
/// 9:00 AM.
void main() {
  StudySession session(
    String id,
    String topicId,
    DateTime start, {
    SessionStatus status = SessionStatus.planned,
  }) => StudySession(
    id: id,
    examId: biologyExam.id,
    topicId: topicId,
    plannedStart: start,
    plannedMinutes: 30,
    status: status,
    planId: 'plan-1',
  );

  final topics = [
    Topic(
      id: 'cells',
      examId: biologyExam.id,
      name: 'Cells',
      estimatedMinutes: 90,
    ),
    Topic(
      id: 'gen',
      examId: biologyExam.id,
      name: 'Genetics',
      estimatedMinutes: 60,
    ),
  ];

  final weekdays = WeeklyAvailability({
    for (var day = DateTime.monday; day <= DateTime.friday; day++)
      day: [const TimeWindow.hm(16, 0, 18, 0)],
  });

  Future<void> pumpWith(WidgetTester tester, List<StudySession> sessions) {
    return pumpTendraApp(
      tester,
      auth: FakeAuthRepository(user: testUser),
      exams: FakeExamRepository([biologyExam]),
      topics: FakeTopicRepository(topics),
      availability: FakeAvailabilityRepository(weekly: weekdays),
      sessions: FakeSessionRepository(sessions),
    );
  }

  final todaysPlan = [
    session('s1', 'cells', DateTime(2026, 12, 4, 16)),
    session('s2', 'gen', DateTime(2026, 12, 4, 16, 30)),
    session('s3', 'cells', DateTime(2026, 12, 7, 16)),
  ];

  testWidgets('Home shows Today\'s focus with the up-next session', (
    tester,
  ) async {
    await pumpWith(tester, todaysPlan);

    expect(find.text('TODAY\'S FOCUS'), findsOneWidget);
    expect(find.text('2 sessions today'), findsOneWidget);
    expect(find.text('1 h of study planned for today.'), findsOneWidget);
    expect(find.text('Planned, up next'), findsOneWidget);
    // "Your next step" is gone once a plan exists.
    expect(find.text('YOUR NEXT STEP'), findsNothing);

    // The button opens the focus timer. The timer ticks every second, so
    // pump() instead of pumpAndSettle() (focus_session_test.dart covers it).
    await tester.ensureVisible(find.text('Begin focus session'));
    await tester.tap(find.text('Begin focus session'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('FOCUS SESSION'), findsOneWidget);
    expect(find.text('Start focus'), findsOneWidget);
  });

  testWidgets('with nothing today, Home shows the next day\'s session', (
    tester,
  ) async {
    await pumpWith(tester, [session('s3', 'cells', DateTime(2026, 12, 7, 16))]);

    expect(find.text('UP NEXT'), findsOneWidget);
    expect(find.text('Nothing planned today'), findsOneWidget);
    expect(
      find.text('Your next session is on Monday, 7 December.'),
      findsOneWidget,
    );
    // Future sessions start on their day (approved 8 Dec 2026).
    expect(find.text('Starts Monday'), findsOneWidget);
  });

  testWidgets('the Plan tab shows the chosen day, then the week', (
    tester,
  ) async {
    await pumpWith(tester, todaysPlan);
    await tapVisible(tester, find.text('Plan'));

    expect(find.text('Friday, 4 December'), findsOneWidget);
    expect(find.text('2 sessions, 1 h of study.'), findsOneWidget);
    expect(find.text('Cells'), findsOneWidget);
    expect(find.text('Genetics'), findsOneWidget);

    await tapVisible(tester, find.text('Week'));
    expect(
      find.text(
        '2 sessions, 1 h of study this week. Tap a day to see its sessions.',
      ),
      findsOneWidget,
    );

    await tapVisible(tester, find.byTooltip('Next week'));
    expect(
      find.text(
        '1 session, 30 min of study this week. Tap a day to see its '
        'sessions.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('tapping a session opens its details', (tester) async {
    await pumpWith(tester, todaysPlan);
    await tapVisible(tester, find.text('Plan'));

    await tapVisible(tester, find.text('Genetics'));
    expect(find.text('STUDY SESSION'), findsOneWidget);
    expect(find.text('For Biology Unit Test.'), findsOneWidget);
    expect(find.text('4:30 PM–5:00 PM, 30 minutes.'), findsOneWidget);
  });

  testWidgets('a planned session whose time passed asks for confirmation '
      '(M16, never stored)', (tester) async {
    await pumpWith(tester, [
      session('old', 'cells', DateTime(2026, 12, 3, 16)),
      ...todaysPlan,
    ]);
    await tapVisible(tester, find.text('Plan'));
    await tapVisible(tester, find.text('3'));

    expect(find.text('Thursday, 3 December'), findsOneWidget);
    expect(find.text('Time passed. Confirm what happened.'), findsOneWidget);
  });

  testWidgets('a home week day opens that day on the Plan tab', (tester) async {
    await pumpWith(tester, todaysPlan);

    expect(
      find.text(
        '2 sessions this week. Days with a bar have study planned; tap one '
        'to see it.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('without a plan, the Plan tab leads to generating one', (
    tester,
  ) async {
    await pumpWith(tester, const []);
    await tapVisible(tester, find.text('Plan'));

    expect(find.text('No study plan yet'), findsOneWidget);
    await tapVisible(tester, find.text('Your exams'));
    expect(find.text('Exams'), findsOneWidget);
    expect(find.byTooltip('Back'), findsOneWidget);
  });
}
