import 'package:flutter_test/flutter_test.dart';
import 'package:tendra/domain/models/study_session.dart';
import 'package:tendra/domain/models/topic.dart';
import 'package:tendra/ui/core/ui/session_row.dart';
import 'package:tendra/ui/core/ui/tendra_status_mark.dart';

import '../../fakes/fake_repositories.dart';
import '../../helpers/pump_app.dart';

/// Progress (MVP step 12, PRG-01, PRG-04, PRG-06). "Now" is Friday
/// 4 December 2026, 9:00 AM; the week runs Monday 30 November to Sunday
/// 6 December. Biology is on Saturday 12 December (8 days).
void main() {
  StudySession session(
    String id,
    String topicId,
    DateTime start,
    SessionStatus status, {
    int? focused,
    bool timer = true,
  }) => StudySession(
    id: id,
    examId: biologyExam.id,
    topicId: topicId,
    plannedStart: start,
    plannedMinutes: 30,
    status: status,
    planId: 'plan-1',
    focusedMinutes: focused,
    startedAt: timer && focused != null ? start : null,
  );

  final topics = FakeTopicRepository([
    Topic(
      id: 'cells',
      examId: biologyExam.id,
      name: 'Cells',
      estimatedMinutes: 90,
      confidence: TopicConfidence.high,
      completionConfirmed: true,
    ),
    Topic(
      id: 'genetics',
      examId: biologyExam.id,
      name: 'Genetics',
      estimatedMinutes: 90,
    ),
  ]);

  final sessions = [
    // Monday: done, 30 min (one leaf).
    session('s1', 'cells', DateTime(2026, 11, 30, 16), SessionStatus.completed,
        focused: 30),
    // Wednesday: partly done, 20 min (no leaf).
    session('s2', 'genetics', DateTime(2026, 12, 2, 16), SessionStatus.partial,
        focused: 20),
    // Thursday: missed, then a planned one whose time passed.
    session('s3', 'cells', DateTime(2026, 12, 3, 16), SessionStatus.missed),
    session('s4', 'genetics', DateTime(2026, 12, 3, 17), SessionStatus.planned),
    // Replaced by a newer plan, and one still to come: not history.
    session('s5', 'cells', DateTime(2026, 12, 3, 18),
        SessionStatus.superseded),
    session('s6', 'genetics', DateTime(2026, 12, 4, 16),
        SessionStatus.planned),
  ];

  Future<void> openProgress(WidgetTester tester) async {
    await tester.tap(find.text('Progress'));
    await tester.pumpAndSettle();
  }

  testWidgets('Overview: "X% prepared" from confirmed minutes only, topic '
      'completion as the student marked it, the week and the leaves', (
    tester,
  ) async {
    await pumpTendraApp(
      tester,
      auth: FakeAuthRepository(user: testUser),
      exams: FakeExamRepository([biologyExam]),
      topics: topics,
      sessions: FakeSessionRepository(sessions),
    );
    await openProgress(tester);

    expect(find.text('Your progress'), findsOneWidget);

    // 50 of 180 estimated minutes (missed and planned minutes never count).
    expect(find.text('27%'), findsOneWidget);
    expect(find.text('prepared'), findsOneWidget);
    expect(
      find.text('50 min of 3 h studied. 2 topics. Exam in 8 days.'),
      findsOneWidget,
    );

    // Completion is the student's mark, not worked out from minutes.
    expect(find.text('Complete'), findsOneWidget);
    expect(find.text('70 min left'), findsOneWidget);

    await tester.ensureVisible(find.text('Focused time'));
    await tester.pumpAndSettle();
    expect(find.text('30 min Monday and 20 min Wednesday.'), findsOneWidget);

    await tester.ensureVisible(find.text('leaf so far'));
    await tester.pumpAndSettle();
    // One completed session of 15+ minutes; the partly done one grows none.
    expect(find.text('1 leaf.'), findsOneWidget);

    // Confidence is shown as words and marks, and only as information.
    expect(find.text('High'), findsOneWidget);
    expect(find.text('Not rated'), findsOneWidget);
  });

  testWidgets('History: newest first, upcoming and replaced sessions left '
      'out, each status as a mark and words', (tester) async {
    await pumpTendraApp(
      tester,
      auth: FakeAuthRepository(user: testUser),
      exams: FakeExamRepository([biologyExam]),
      topics: topics,
      sessions: FakeSessionRepository(sessions),
    );
    await openProgress(tester);
    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();

    expect(find.text('50 min in 2 sessions.'), findsOneWidget);
    expect(find.text('Yesterday, Thursday, 3 December'), findsOneWidget);

    final rows = tester.widgetList<SessionRow>(find.byType(SessionRow));
    expect(rows, hasLength(4));
    // Thursday 5:00 PM first: its time passed, so it asks for confirmation.
    expect(rows.first.topic, 'Genetics');
    expect(rows.first.status, TendraStatus.needsConfirmation);
    expect([for (final r in rows) r.status], [
      TendraStatus.needsConfirmation,
      TendraStatus.missed,
      TendraStatus.partlyDone,
      TendraStatus.done,
    ]);
  });

  testWidgets('empty states: no exams on Overview, no sessions in History', (
    tester,
  ) async {
    await pumpTendraApp(tester, auth: FakeAuthRepository(user: testUser));
    await openProgress(tester);
    expect(find.text('Nothing to track yet'), findsOneWidget);

    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(find.text('No study history yet'), findsOneWidget);
    expect(find.text('No study time confirmed this week yet.'), findsOneWidget);
  });
}
