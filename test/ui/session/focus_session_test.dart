import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tendra/domain/models/availability.dart';
import 'package:tendra/domain/models/study_session.dart';
import 'package:tendra/domain/models/topic.dart';

import '../../fakes/fake_repositories.dart';
import '../../helpers/pump_app.dart';

/// Focus session (MVP step 7, M8): start, pause, resume, the time-up pause,
/// keep going, finish, end early, interruption and "Mark topic complete?".
///
/// The timer ticks every second, so these tests use pump() instead of
/// pumpAndSettle() while the timer screen is open, and move [now] forward
/// to make time pass. "Now" starts at Friday 4 December 2026, 9:00 AM.
void main() {
  late DateTime now;

  setUp(() => now = testNow);

  StudySession session(
    String id,
    String topicId,
    DateTime start, {
    SessionStatus status = SessionStatus.planned,
    DateTime? startedAt,
  }) => StudySession(
    id: id,
    examId: biologyExam.id,
    topicId: topicId,
    plannedStart: start,
    plannedMinutes: 30,
    status: status,
    planId: 'plan-1',
    startedAt: startedAt,
  );

  final weekdays = WeeklyAvailability({
    for (var day = DateTime.monday; day <= DateTime.friday; day++)
      day: [const TimeWindow.hm(16, 0, 18, 0)],
  });

  Future<void> pumpWith(
    WidgetTester tester, {
    required FakeSessionRepository sessions,
    FakeTopicRepository? topics,
    FakePreferencesRepository? preferences,
  }) {
    return pumpTendraApp(
      tester,
      auth: FakeAuthRepository(user: testUser),
      exams: FakeExamRepository([biologyExam]),
      topics:
          topics ??
          FakeTopicRepository([
            Topic(
              id: 'cells',
              examId: biologyExam.id,
              name: 'Cells',
              estimatedMinutes: 90,
            ),
          ]),
      availability: FakeAvailabilityRepository(weekly: weekdays),
      sessions: sessions,
      preferences: preferences,
      clock: () => now,
    );
  }

  /// Taps without waiting for the screen to settle (the timer never does).
  Future<void> tapNow(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pump();
    await tester.tap(finder);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  /// Moves the clock forward and lets the timer tick.
  Future<void> passTime(WidgetTester tester, Duration duration) async {
    now = now.add(duration);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
  }

  testWidgets('start, pause, resume, then the time-up pause and Finish', (
    tester,
  ) async {
    final sessions = FakeSessionRepository([
      session('s1', 'cells', DateTime(2026, 12, 4, 16)),
    ]);
    await pumpWith(tester, sessions: sessions);

    // Today's sessions may start early (approved 8 Dec 2026).
    await tapNow(tester, find.text('Begin focus session'));
    expect(find.byTooltip('Timer settings'), findsOneWidget);
    expect(find.text('30:00'), findsOneWidget);
    expect(find.text('30 minutes planned'), findsOneWidget);

    await tapNow(tester, find.text('Start focus'));
    expect(sessions.byId('s1').status, SessionStatus.inProgress);

    await passTime(tester, const Duration(minutes: 10));
    expect(find.text('20:00'), findsOneWidget);
    expect(find.text('left of 30 minutes'), findsOneWidget);

    // Paused time never counts as focus.
    await tapNow(tester, find.text('Pause'));
    await passTime(tester, const Duration(minutes: 5));
    expect(find.text('20:00'), findsOneWidget);
    expect(find.text('Paused. 20:00 left.'), findsOneWidget);

    await tapNow(tester, find.text('Resume'));
    expect(sessions.byId('s1').pausedSeconds, 5 * 60);

    // "Stop and ask" (the default): the timer pauses at the planned time.
    await passTime(tester, const Duration(minutes: 21));
    await tester.pump();
    expect(find.text('Your planned 30 minutes are up'), findsOneWidget);
    expect(sessions.byId('s1').isPaused, isTrue);
    expect(sessions.byId('s1').status, SessionStatus.inProgress);

    // Completion always needs Finish (M8).
    await tapNow(tester, find.text('Finish'));
    final saved = sessions.byId('s1');
    expect(saved.status, SessionStatus.completed);
    expect(saved.focusedMinutes, 30);
    expect(find.text('SESSION DONE'), findsOneWidget);
    expect(
      find.text('Your Biology Unit Test tree grew a leaf. It has 1 leaf.'),
      findsOneWidget,
    );
    // 30 of 90 estimated minutes: no "Mark complete" offer yet.
    expect(find.textContaining('Mark Cells complete'), findsNothing);

    await tapNow(tester, find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Timer settings'), findsNothing);
  });

  testWidgets('"Keep going" counts past the planned time; End early saves '
      'it as partly done', (tester) async {
    final sessions = FakeSessionRepository([
      session('s1', 'cells', DateTime(2026, 12, 4, 16)),
    ]);
    await pumpWith(
      tester,
      sessions: sessions,
      preferences: FakePreferencesRepository(TimerMode.keepGoing),
    );

    await tapNow(tester, find.text('Begin focus session'));
    await tapNow(tester, find.text('Start focus'));
    await passTime(tester, const Duration(minutes: 35));
    expect(find.text('+05:00'), findsOneWidget);
    expect(find.text('Your planned 30 minutes are up'), findsNothing);

    await tapNow(tester, find.text('End early'));
    expect(find.text('End early?'), findsOneWidget);
    await tapNow(
      tester,
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('End early'),
      ),
    );

    final saved = sessions.byId('s1');
    expect(saved.status, SessionStatus.partial);
    expect(saved.focusedMinutes, 35);
    expect(find.text('SESSION PARTLY DONE'), findsOneWidget);
    // Ending early grows no leaf (M23), but the minutes count.
    expect(
      find.text('Ending early grows no leaf, but these minutes still count.'),
      findsOneWidget,
    );
  });

  testWidgets('reaching the estimate offers "Mark topic complete", and only '
      'the student marks it', (tester) async {
    final topics = FakeTopicRepository([
      Topic(
        id: 'cells',
        examId: biologyExam.id,
        name: 'Cells',
        estimatedMinutes: 30,
      ),
    ]);
    final sessions = FakeSessionRepository([
      session('s1', 'cells', DateTime(2026, 12, 4, 16)),
    ]);
    await pumpWith(tester, sessions: sessions, topics: topics);

    await tapNow(tester, find.text('Begin focus session'));
    await tapNow(tester, find.text('Start focus'));
    await passTime(tester, const Duration(minutes: 30));
    await tester.pump();
    await tapNow(tester, find.text('Finish'));

    expect(
      find.text('You have reached your estimate for Cells'),
      findsOneWidget,
    );
    // Never automatic (PD-002).
    expect(topics.topics.single.completionConfirmed, isFalse);

    await tapNow(tester, find.text('Mark Cells complete'));
    expect(topics.topics.single.completionConfirmed, isTrue);
    expect(find.text('Cells is marked complete.'), findsOneWidget);
  });

  testWidgets('a session left running when the app closed is interrupted, '
      'and the student confirms what happened', (tester) async {
    final sessions = FakeSessionRepository([
      session(
        's1',
        'cells',
        DateTime(2026, 12, 4, 8, 30),
        status: SessionStatus.inProgress,
        startedAt: DateTime(2026, 12, 4, 8, 40),
      ),
      session('s2', 'cells', DateTime(2026, 12, 4, 16)),
    ]);
    await pumpWith(tester, sessions: sessions);

    // The app start check marks it interrupted, and keeps the time (O-1).
    expect(sessions.byId('s1').status, SessionStatus.interrupted);
    expect(sessions.byId('s1').interruptedAt, testNow);

    await tapVisible(tester, find.text('Interrupted. Confirm what happened.'));
    // 8:40 to 9:00: 20 minutes on the timer is the starting guess.
    expect(find.text('20 minutes'), findsOneWidget);
    await tapVisible(tester, find.byTooltip('Five minutes more'));
    expect(find.text('25 minutes'), findsOneWidget);

    await tapVisible(tester, find.text('I did part of it'));
    final saved = sessions.byId('s1');
    expect(saved.status, SessionStatus.partial);
    expect(saved.focusedMinutes, 25);
    expect(saved.interruptedAt, testNow);
  });
}
