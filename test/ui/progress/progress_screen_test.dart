import 'package:flutter_test/flutter_test.dart';
import 'package:tendra/domain/models/exam.dart';
import 'package:tendra/domain/models/study_session.dart';
import 'package:tendra/domain/models/topic.dart';

import '../../fakes/fake_repositories.dart';
import '../../helpers/pump_app.dart';

/// Progress, simpler version (MVP step 12, approved 9 Dec 2026). "Now" is
/// Friday 4 December 2026, 9:00 AM; the week runs Monday 30 November to
/// Sunday 6 December. Biology is on Saturday 12 December (8 days).
void main() {
  StudySession session(
    String id,
    String topicId,
    DateTime start,
    SessionStatus status, {
    int? focused,
  }) => StudySession(
    id: id,
    examId: biologyExam.id,
    topicId: topicId,
    plannedStart: start,
    plannedMinutes: 30,
    status: status,
    planId: 'plan-1',
    focusedMinutes: focused,
    startedAt: focused != null ? start : null,
    endedAt: focused != null ? start.add(const Duration(minutes: 30)) : null,
  );

  FakeTopicRepository topics() => FakeTopicRepository([
    Topic(
      id: 'cells',
      examId: biologyExam.id,
      name: 'Cells',
      estimatedMinutes: 90,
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

  Future<void> openProgress(
    WidgetTester tester, {
    List<Exam>? exams,
    List<StudySession>? stored,
  }) async {
    await pumpTendraApp(
      tester,
      auth: FakeAuthRepository(user: testUser),
      exams: FakeExamRepository(exams ?? [biologyExam]),
      topics: topics(),
      sessions: FakeSessionRepository(stored ?? sessions),
    );
    await tester.tap(find.text('Progress'));
    await tester.pumpAndSettle();
  }

  testWidgets('Overview: "X% prepared" from confirmed minutes only, and a '
      'topic list with leaves and the student\'s own completion', (
    tester,
  ) async {
    await openProgress(tester);

    // 50 of 180 estimated minutes (missed and planned minutes never count).
    expect(find.text('27%'), findsOneWidget);
    expect(find.text('prepared'), findsOneWidget);
    expect(
      find.text('50 min of 3 h studied. Exam in 8 days.'),
      findsOneWidget,
    );

    // The topic list says the same as the tree, in words.
    await tester.ensureVisible(find.text('1 leaf. Marked complete.'));
    expect(find.text('1 leaf. Marked complete.'), findsOneWidget);
    expect(find.text('No leaves yet. 1 session planned.'), findsOneWidget);
    expect(find.text('33%'), findsWidgets); // Cells: 30 of 90
    expect(find.text('22%'), findsWidgets); // Genetics: 20 of 90

  });

  testWidgets('"What do these mean?" explains Tendra\'s words', (
    tester,
  ) async {
    await openProgress(tester);

    await tapVisible(tester, find.text('What do these mean?'));
    expect(find.text('How to read your progress'), findsOneWidget);
    expect(find.text('Prepared'), findsOneWidget);
    expect(find.text('Branch'), findsOneWidget);
    expect(find.text('Leaf'), findsOneWidget);
    expect(find.text('Marked complete'), findsOneWidget);

    await tapVisible(tester, find.text('Got it'));
    expect(find.text('How to read your progress'), findsNothing);
  });

  testWidgets('with two exams, the exam name switches the Overview', (
    tester,
  ) async {
    final chemistry = Exam(
      id: 'exam-chem',
      title: 'Chemistry Quiz',
      subject: 'Chemistry',
      examDate: DateTime(2026, 12, 19),
    );
    await openProgress(tester, exams: [biologyExam, chemistry]);

    expect(find.text('Biology Unit Test'), findsOneWidget);
    await tester.tap(find.text('Biology Unit Test'));
    await tester.pumpAndSettle();
    expect(find.text('Show progress for'), findsOneWidget);

    await tester.tap(find.text('Chemistry Quiz'));
    await tester.pumpAndSettle();
    expect(find.text('Chemistry Quiz'), findsOneWidget);
    expect(find.text('No topics yet. Each topic you add grows one branch.'),
        findsOneWidget);
  });

  testWidgets('History: this week\'s minutes, newest first, upcoming and '
      'replaced sessions left out, each status in words', (tester) async {
    await openProgress(tester);
    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();

    expect(find.text('50'), findsOneWidget);
    expect(find.text('min studied'), findsOneWidget);
    expect(find.text('2 sessions studied. 1 leaf grown.'), findsOneWidget);

    // Four past sessions; s5 (replaced) and s6 (upcoming) are not listed.
    final words = [
      'Confirm',
      'Missed',
      'Partly done, 20 min',
      'Done, 30 min',
    ];
    for (final word in words) {
      await tester.ensureVisible(find.text(word));
      expect(find.text(word), findsOneWidget);
    }
    expect(find.text('Yesterday, 5:00 PM'), findsOneWidget);
    double top(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(top('Confirm'), lessThan(top('Missed')));
    expect(top('Missed'), lessThan(top('Partly done, 20 min')));
    expect(top('Partly done, 20 min'), lessThan(top('Done, 30 min')));
  });

  testWidgets('empty states: no exams on Overview, no sessions in History', (
    tester,
  ) async {
    await pumpTendraApp(tester, auth: FakeAuthRepository(user: testUser));
    await tester.tap(find.text('Progress'));
    await tester.pumpAndSettle();
    expect(find.text('Nothing to track yet'), findsOneWidget);

    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(find.text('No study history yet'), findsOneWidget);
    expect(find.text('0 sessions studied. 0 leaves grown.'), findsOneWidget);
  });
}
