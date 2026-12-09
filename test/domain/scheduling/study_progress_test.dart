import 'package:flutter_test/flutter_test.dart';
import 'package:tendra/domain/models/study_session.dart';
import 'package:tendra/domain/scheduling/study_progress.dart';

/// Credited minutes, leaves and the focus clock (M3, M8, D4).
void main() {
  StudySession session(
    String topicId,
    SessionStatus status, {
    int? focused,
    DateTime? ended,
    String examId = 'bio',
  }) => StudySession(
    id: '$topicId-$status-$focused',
    examId: examId,
    topicId: topicId,
    plannedStart: DateTime(2026, 12, 4, 16),
    plannedMinutes: 30,
    status: status,
    focusedMinutes: focused,
    endedAt: ended,
  );

  test('only completed and partly done sessions credit focused minutes', () {
    final sessions = [
      session('cells', SessionStatus.completed, focused: 32),
      session('cells', SessionStatus.partial, focused: 12),
      session('cells', SessionStatus.planned),
      session('cells', SessionStatus.interrupted, focused: 20),
      session('cells', SessionStatus.missed),
      session('gen', SessionStatus.completed, focused: 30),
    ];
    expect(StudyProgress.creditedByTopic(sessions), {'cells': 44, 'gen': 30});
    expect(StudyProgress.creditedForExam(sessions, 'bio'), 74);
  });

  test('one leaf per 30 minutes; leftovers carry over (D4)', () {
    expect(StudyProgress.leavesFor(29), 0);
    expect(StudyProgress.leavesFor(30), 1);
    expect(StudyProgress.leavesFor(45), 1);
    expect(StudyProgress.leavesFor(45 + 15), 2); // 45, then 15 more
  });

  test('leaves grown today are counted separately', () {
    final now = DateTime(2026, 12, 4, 18);
    final leaves = StudyProgress.leavesForExam(
      [
        session(
          'cells',
          SessionStatus.completed,
          focused: 45,
          ended: DateTime(2026, 12, 3, 17),
        ),
        session(
          'gen',
          SessionStatus.completed,
          focused: 30,
          ended: DateTime(2026, 12, 4, 16, 30),
        ),
      ],
      'bio',
      now,
    );
    // 45 yesterday = 1 leaf; 75 in all = 2 leaves, so 1 grew today.
    expect(leaves.total, 2);
    expect(leaves.today, 1);
  });

  test('remaining work never goes below zero', () {
    expect(StudyProgress.remainingMinutes(90, 30), 60);
    expect(StudyProgress.remainingMinutes(90, 120), 0);
  });

  test('the focus clock leaves out every pause (M8)', () {
    final running = StudySession(
      id: 's',
      examId: 'bio',
      topicId: 'cells',
      plannedStart: DateTime(2026, 12, 4, 16),
      plannedMinutes: 30,
      status: SessionStatus.inProgress,
      startedAt: DateTime(2026, 12, 4, 16),
      pausedSeconds: 120,
    );
    expect(running.focusedSecondsAt(DateTime(2026, 12, 4, 16, 10)), 480);

    final paused = StudySession(
      id: 's',
      examId: 'bio',
      topicId: 'cells',
      plannedStart: DateTime(2026, 12, 4, 16),
      plannedMinutes: 30,
      status: SessionStatus.inProgress,
      startedAt: DateTime(2026, 12, 4, 16),
      pausedAt: DateTime(2026, 12, 4, 16, 5),
    );
    // Paused at 5 minutes: later time does not count.
    expect(paused.focusedSecondsAt(DateTime(2026, 12, 4, 17)), 300);
  });

  test('timer mode reads the stored value, stopping by default', () {
    expect(TimerMode.fromStored('continue'), TimerMode.keepGoing);
    expect(TimerMode.fromStored('stop'), TimerMode.stopAtPlanned);
    expect(TimerMode.fromStored(null), TimerMode.stopAtPlanned);
  });
}
