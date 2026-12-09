import 'package:flutter_test/flutter_test.dart';
import 'package:tendra/domain/models/study_session.dart';
import 'package:tendra/domain/scheduling/study_progress.dart';
import 'package:tendra/ui/dev/demo_data.dart';

import '../../fakes/fake_repositories.dart';
import '../../helpers/pump_app.dart';

/// The demo account filler (owner request, 10 Dec 2026).
void main() {
  test('fills an empty account with a believable past week', () async {
    final exams = FakeExamRepository();
    final topics = FakeTopicRepository();
    final availability = FakeAvailabilityRepository();
    final sessions = FakeSessionRepository();
    final seeder = DemoDataSeeder(
      exams: exams,
      topics: topics,
      availability: availability,
      sessions: sessions,
      now: testNow,
    );

    await seeder.seed();

    expect(exams.exams.map((e) => e.title), [
      'Biology Unit Test',
      'Chemistry Quiz',
    ]);
    expect(topics.topics, hasLength(5));
    expect(
      topics.topics.where((t) => t.completionConfirmed).map((t) => t.name),
      ['Cell Structure'],
    );

    int count(SessionStatus status) =>
        sessions.sessions.where((s) => s.status == status).length;
    expect(sessions.sessions, hasLength(9));
    expect(count(SessionStatus.completed), 5);
    expect(count(SessionStatus.partial), 1);
    expect(count(SessionStatus.missed), 1);
    expect(count(SessionStatus.interrupted), 1);
    expect(count(SessionStatus.planned), 1);

    // Every session is in the past; the plan is generated live in the demo.
    expect(
      sessions.sessions.every((s) => s.plannedStart.isBefore(testNow)),
      isTrue,
    );

    // Five leaves: four for Biology, one for Chemistry (M23).
    final bio = exams.exams.first.id;
    expect(
      StudyProgress.leavesForExam(sessions.sessions, bio, testNow).total,
      4,
    );
  });

  test('never mixes demo data into an account that has exams', () async {
    final seeder = DemoDataSeeder(
      exams: FakeExamRepository([biologyExam]),
      topics: FakeTopicRepository(),
      availability: FakeAvailabilityRepository(),
      sessions: FakeSessionRepository(),
      now: testNow,
    );
    expect(seeder.seed(), throwsStateError);
  });
}
