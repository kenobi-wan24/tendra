import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tendra/data/repositories/session_repository.dart';
import 'package:tendra/domain/models/availability.dart';
import 'package:tendra/domain/models/study_session.dart';
import 'package:tendra/domain/models/topic.dart';
import 'package:tendra/domain/scheduling/study_progress.dart';
import 'package:tendra/ui/session/view_models/confirm_passed_view_model.dart';
import 'package:tendra/utils/clock.dart';

import '../../fakes/fake_repositories.dart';
import '../../helpers/pump_app.dart';

/// Missed sessions (MVP step 9, M16, H10): a planned session whose time
/// passed without the timer needs the student's confirmation: missed,
/// partly done or done. "Now" is Friday 4 December 2026, 9:00 AM.
void main() {
  StudySession session(
    String id,
    DateTime start, {
    SessionStatus status = SessionStatus.planned,
    int? focusedMinutes,
  }) => StudySession(
    id: id,
    examId: biologyExam.id,
    topicId: 'cells',
    plannedStart: start,
    plannedMinutes: 30,
    status: status,
    planId: 'plan-1',
    focusedMinutes: focusedMinutes,
  );

  // Thursday: two sessions passed without the timer, one was done.
  final passed1 = session('p1', DateTime(2026, 12, 3, 16));
  final passed2 = session('p2', DateTime(2026, 12, 3, 16, 30));
  final done = session(
    'c1',
    DateTime(2026, 12, 3, 17),
    status: SessionStatus.completed,
    focusedMinutes: 30,
  );
  // Friday afternoon: still to come.
  final upcoming = session('u1', DateTime(2026, 12, 4, 16));

  final weekdays = WeeklyAvailability({
    for (var day = DateTime.monday; day <= DateTime.friday; day++)
      day: [const TimeWindow.hm(16, 0, 18, 0)],
  });

  Future<void> pumpWith(WidgetTester tester, FakeSessionRepository sessions) {
    return pumpTendraApp(
      tester,
      auth: FakeAuthRepository(user: testUser),
      exams: FakeExamRepository([biologyExam]),
      topics: FakeTopicRepository([
        Topic(
          id: 'cells',
          examId: biologyExam.id,
          name: 'Cells',
          estimatedMinutes: 180,
        ),
      ]),
      availability: FakeAvailabilityRepository(weekly: weekdays),
      sessions: sessions,
    );
  }

  testWidgets('Home says which sessions need you; "Mark all as missed" '
      'asks first and changes only those sessions', (tester) async {
    final sessions = FakeSessionRepository([passed1, passed2, done, upcoming]);
    await pumpWith(tester, sessions);

    expect(find.text('2 sessions need you'), findsOneWidget);
    await tapVisible(tester, find.text('Confirm what happened'));
    expect(find.text('NEEDS YOU'), findsOneWidget);

    // Asks first; Cancel changes nothing.
    await tapVisible(tester, find.text('Mark all 2 as missed'));
    expect(find.text('Mark 2 sessions as missed?'), findsOneWidget);
    await tapVisible(tester, find.text('Cancel'));
    expect(sessions.byId('p1').status, SessionStatus.planned);

    await tapVisible(tester, find.text('Mark all 2 as missed'));
    await tapVisible(tester, find.text('Mark as missed'));

    expect(sessions.lastMissedBatch, ['p1', 'p2']);
    expect(sessions.byId('p1').status, SessionStatus.missed);
    expect(sessions.byId('p1').focusedMinutes, 0);
    expect(sessions.byId('p1').confirmedAt, testNow);
    expect(sessions.byId('p2').status, SessionStatus.missed);
    // Finished and upcoming sessions are untouched (PD-005).
    expect(sessions.byId('c1').status, SessionStatus.completed);
    expect(sessions.byId('c1').focusedMinutes, 30);
    expect(sessions.byId('u1').status, SessionStatus.planned);
    // Nothing is left to confirm: the sheet and the panel are gone.
    expect(find.text('NEEDS YOU'), findsNothing);
    expect(find.textContaining('need you'), findsNothing);
  });

  testWidgets('"Done" without the timer credits only the minutes the '
      'student confirms', (tester) async {
    final sessions = FakeSessionRepository([passed1, upcoming]);
    await pumpWith(tester, sessions);

    expect(find.text('1 session needs you'), findsOneWidget);
    await tapVisible(tester, find.text('Confirm what happened'));
    // One session: its details open straight away.
    expect(find.text('STUDY SESSION'), findsOneWidget);
    expect(find.text('Choose what happened.'), findsOneWidget);

    await tapVisible(tester, find.text('Done'));
    // The planned length is a suggestion, shown as one.
    expect(find.textContaining('Planned: 30 minutes.'), findsOneWidget);
    expect(find.text('Save as done, 30 minutes'), findsOneWidget);

    await tapVisible(tester, find.byTooltip('Five minutes less'));
    await tapVisible(tester, find.text('Save as done, 25 minutes'));

    final saved = sessions.byId('p1');
    expect(saved.status, SessionStatus.completed);
    expect(saved.focusedMinutes, 25);
    expect(saved.creditedMinutes, 25);
    expect(saved.confirmedAt, testNow);
    // 25 confirmed minutes, completed: it grows one leaf (M23).
    expect(StudyProgress.growsLeaf(saved), isTrue);
    expect(find.text('STUDY SESSION'), findsNothing);
  });

  testWidgets('"Missed" credits nothing and keeps the session', (tester) async {
    final sessions = FakeSessionRepository([passed1, upcoming]);
    await pumpWith(tester, sessions);

    await tapVisible(tester, find.text('Confirm what happened'));
    await tapVisible(tester, find.text('Missed'));
    expect(
      find.text('The work stays with Cells, so your next plan includes it.'),
      findsOneWidget,
    );
    await tapVisible(tester, find.text('Save as missed'));

    final saved = sessions.byId('p1');
    expect(saved.status, SessionStatus.missed);
    expect(saved.focusedMinutes, 0);
    expect(saved.creditedMinutes, 0);
  });

  test('"Mark all as missed" skips sessions that no longer need '
      'confirmation', () async {
    final repository = FakeSessionRepository([passed1, done, upcoming]);
    final container = ProviderContainer(
      overrides: [
        sessionRepositoryProvider.overrideWithValue(repository),
        clockProvider.overrideWithValue(() => testNow),
      ],
    );
    addTearDown(container.dispose);
    container.listen(sessionsProvider, (_, _) {});
    container.listen(confirmPassedViewModelProvider, (_, _) {});
    await container.read(sessionsProvider.future);

    final marked = await container
        .read(confirmPassedViewModelProvider.notifier)
        .markAllMissed(['p1', 'c1', 'u1']);

    expect(marked, 1);
    expect(repository.lastMissedBatch, ['p1']);
    expect(repository.byId('c1').status, SessionStatus.completed);
    expect(repository.byId('u1').status, SessionStatus.planned);
  });
}
