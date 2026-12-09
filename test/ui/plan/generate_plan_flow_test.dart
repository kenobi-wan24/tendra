import 'package:flutter_test/flutter_test.dart';
import 'package:tendra/domain/models/availability.dart';
import 'package:tendra/domain/models/exam.dart';
import 'package:tendra/domain/models/study_session.dart';
import 'package:tendra/domain/models/topic.dart';

import '../../fakes/fake_repositories.dart';
import '../../helpers/pump_app.dart';

/// Generate plan (PD-001, M17): choose exams, review, then save in one
/// batch. "Now" in these tests is Friday 4 December 2026, 9:00 AM.
void main() {
  // Weekdays 4:00–6:00 PM.
  final weekdays = WeeklyAvailability({
    for (var day = DateTime.monday; day <= DateTime.friday; day++)
      day: [const TimeWindow.hm(16, 0, 18, 0)],
  });

  final chemistry = Exam(
    id: 'exam-chem',
    title: 'Chemistry Quiz',
    subject: 'Chemistry',
    examDate: DateTime(2026, 12, 5), // Saturday: only Friday is free
  );

  Topic topic(String id, String examId, int minutes) =>
      Topic(id: id, examId: examId, name: id, estimatedMinutes: minutes);

  late FakeSessionRepository sessions;

  setUp(() => sessions = FakeSessionRepository());

  Future<void> pumpHome(
    WidgetTester tester, {
    List<Exam>? exams,
    List<Topic>? topics,
    WeeklyAvailability? weekly,
  }) {
    return pumpTendraApp(
      tester,
      auth: FakeAuthRepository(user: testUser),
      exams: FakeExamRepository(exams ?? [biologyExam]),
      topics: FakeTopicRepository(
        topics ??
            [
              topic('Cells', biologyExam.id, 90),
              topic('Genetics', biologyExam.id, 60),
            ],
      ),
      availability: FakeAvailabilityRepository(weekly: weekly ?? weekdays),
      sessions: sessions,
    );
  }

  testWidgets('Home leads to a reviewed plan that is saved in one batch', (
    tester,
  ) async {
    await pumpHome(tester);
    expect(find.text('Ready to plan'), findsOneWidget);

    await tapVisible(tester, find.text('Generate study plan'));
    expect(find.text('STUDY PLAN'), findsOneWidget);
    expect(find.text('All upcoming exams'), findsOneWidget);

    await tapVisible(tester, find.text('Create my plan'));
    expect(find.text('YOUR NEW PLAN'), findsOneWidget);
    // Friday 4:00–6:00 PM holds two sessions of each topic; the last Cells
    // session goes to Monday (no weekend study times).
    expect(
      find.text(
        '5 sessions, 2 h 30 min of study, from Friday, 4 December to '
        'Monday, 7 December.',
      ),
      findsOneWidget,
    );
    // Nothing is saved while reviewing.
    expect(sessions.sessions, isEmpty);

    await tapVisible(tester, find.text('Save this plan'));

    expect(sessions.savedScopes, ['all']);
    expect(sessions.sessions, hasLength(5));
    expect(
      sessions.sessions.every((s) => s.status == SessionStatus.planned),
      isTrue,
    );
    // Back on Home, the up-next card shows what to study now, and the
    // rest of today follows below it.
    expect(find.text('Begin focus session'), findsOneWidget);
    expect(find.text('LATER TODAY'), findsOneWidget);
  });

  testWidgets('a new plan replaces upcoming planned sessions but keeps '
      'finished ones (M17)', (tester) async {
    sessions = FakeSessionRepository([
      StudySession(
        id: 'old-planned',
        examId: biologyExam.id,
        topicId: 'Cells',
        plannedStart: DateTime(2026, 12, 7, 16),
        plannedMinutes: 30,
        status: SessionStatus.planned,
        planId: 'plan-0',
      ),
      StudySession(
        id: 'finished',
        examId: biologyExam.id,
        topicId: 'Cells',
        plannedStart: DateTime(2026, 12, 4, 16),
        plannedMinutes: 30,
        status: SessionStatus.completed,
        planId: 'plan-0',
      ),
    ]);
    await pumpHome(tester);

    // With a plan, Quick Create starts a new one.
    await tapVisible(tester, find.byTooltip('Create'));
    await tapVisible(tester, find.text('Generate study plan'));
    await tapVisible(tester, find.text('Create my plan'));
    expect(
      find.text(
        'This replaces 1 upcoming session from your current plan. Finished '
        'sessions stay as they are.',
      ),
      findsOneWidget,
    );

    await tapVisible(tester, find.text('Save this plan'));

    final old = sessions.sessions.firstWhere((s) => s.id == 'old-planned');
    expect(old.status, SessionStatus.superseded); // kept, not deleted
    expect(old.supersededByPlanId, isNotNull);
    final finished = sessions.sessions.firstWhere((s) => s.id == 'finished');
    expect(finished.status, SessionStatus.completed); // untouched
    // The finished session's time stays busy: nothing new overlaps it.
    final fresh = sessions.sessions.where(
      (s) => s.status == SessionStatus.planned,
    );
    expect(
      fresh.any((s) => s.plannedStart == DateTime(2026, 12, 4, 16)),
      isFalse,
    );
  });

  testWidgets('work that does not fit is reported, not dropped', (
    tester,
  ) async {
    await pumpHome(
      tester,
      exams: [chemistry],
      topics: [topic('Acids', chemistry.id, 120)],
    );

    await tapVisible(tester, find.text('Generate study plan'));
    await tapVisible(tester, find.text('Create my plan'));

    expect(find.text('Some study time doesn\'t fit'), findsOneWidget);
    expect(
      find.text('Acids, for Chemistry Quiz: 1 h left over.'),
      findsOneWidget,
    );
    // What does fit can still be saved.
    await tapVisible(tester, find.text('Save this plan'));
    expect(sessions.sessions, hasLength(2));
  });

  testWidgets('one exam can be planned on its own (PD-001)', (tester) async {
    await pumpHome(
      tester,
      exams: [biologyExam, chemistry],
      topics: [
        topic('Cells', biologyExam.id, 60),
        topic('Acids', chemistry.id, 60),
      ],
    );

    await tapVisible(tester, find.text('Generate study plan'));
    await tapVisible(tester, find.text('Biology Unit Test'));
    await tapVisible(tester, find.text('Create my plan'));
    await tapVisible(tester, find.text('Save this plan'));

    expect(sessions.savedScopes, [biologyExam.id]);
    expect(sessions.sessions.every((s) => s.examId == biologyExam.id), isTrue);
  });

  testWidgets('"Change exams" goes back without saving', (tester) async {
    await pumpHome(tester);

    await tapVisible(tester, find.text('Generate study plan'));
    await tapVisible(tester, find.text('Create my plan'));
    await tapVisible(tester, find.text('Change exams'));

    expect(find.text('WHICH EXAMS'), findsOneWidget);
    expect(sessions.savedScopes, isEmpty);
  });

  testWidgets('without study times, it explains what is missing', (
    tester,
  ) async {
    await pumpHome(tester, weekly: WeeklyAvailability.empty);

    // Quick Create also opens Generate plan.
    await tapVisible(tester, find.byTooltip('Create'));
    await tapVisible(tester, find.text('Generate study plan'));
    await tapVisible(tester, find.text('Create my plan'));

    expect(
      find.text(
        'Set your study times first, so Tendra knows when you can study.',
      ),
      findsOneWidget,
    );
    expect(sessions.savedScopes, isEmpty);
  });
}
