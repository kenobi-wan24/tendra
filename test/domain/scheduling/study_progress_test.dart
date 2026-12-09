import 'package:flutter_test/flutter_test.dart';
import 'package:tendra/domain/models/study_session.dart';
import 'package:tendra/domain/scheduling/study_progress.dart';

/// Credited minutes, leaves and the focus clock (M3, M8, M23).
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

  group('leaves (M23: one completed session of 15+ minutes = one leaf)', () {
    final now = DateTime(2026, 12, 4, 18);
    int leaves(List<StudySession> sessions) =>
        StudyProgress.leavesForExam(sessions, 'bio', now).total;
    StudySession done(String id, int minutes) => StudySession(
      id: id,
      examId: 'bio',
      topicId: 'cells',
      plannedStart: DateTime(2026, 12, 4, 16),
      plannedMinutes: 30,
      status: SessionStatus.completed,
      focusedMinutes: minutes,
      endedAt: DateTime(2026, 12, 4, 16, 30),
    );

    test('a completed 15-minute session grows one leaf', () {
      expect(leaves([done('a', 15)]), 1);
    });

    test('a completed session under 15 minutes grows none', () {
      expect(leaves([done('a', 14)]), 0);
      expect(leaves([done('b', 0)]), 0);
    });

    test('a completed 20-minute session grows one leaf', () {
      expect(leaves([done('a', 20)]), 1);
    });

    test('a completed 90-minute session still grows exactly one leaf', () {
      expect(leaves([done('a', 90)]), 1);
    });

    test('partly done grows no leaf, but its minutes still count', () {
      final partial = session('cells', SessionStatus.partial, focused: 40);
      expect(leaves([partial]), 0);
      expect(StudyProgress.creditedForExam([partial], 'bio'), 40);
    });

    test('missed grows no leaf and credits no minutes', () {
      final missed = session('cells', SessionStatus.missed, focused: 0);
      expect(leaves([missed]), 0);
      expect(StudyProgress.creditedForExam([missed], 'bio'), 0);
    });

    test('moved (superseded) and still-to-confirm sessions grow none', () {
      expect(leaves([session('cells', SessionStatus.superseded)]), 0);
      // Planned and its time passed: it needs confirmation (M16).
      expect(leaves([session('cells', SessionStatus.planned)]), 0);
    });

    test('interrupted grows none until confirmed; confirmed done grows one '
        'with 15+ minutes; confirmed partly done grows none', () {
      final interrupted = StudySession(
        id: 'i',
        examId: 'bio',
        topicId: 'cells',
        plannedStart: DateTime(2026, 12, 4, 16),
        plannedMinutes: 30,
        status: SessionStatus.interrupted,
        startedAt: DateTime(2026, 12, 4, 16),
        interruptedAt: DateTime(2026, 12, 4, 17),
      );
      expect(leaves([interrupted]), 0);

      StudySession confirmed(SessionStatus status, int minutes) => StudySession(
        id: 'i',
        examId: 'bio',
        topicId: 'cells',
        plannedStart: interrupted.plannedStart,
        plannedMinutes: 30,
        status: status,
        focusedMinutes: minutes,
        interruptedAt: interrupted.interruptedAt,
        endedAt: DateTime(2026, 12, 4, 17, 5),
      );
      expect(leaves([confirmed(SessionStatus.completed, 20)]), 1);
      expect(leaves([confirmed(SessionStatus.completed, 10)]), 0);
      expect(leaves([confirmed(SessionStatus.partial, 25)]), 0);
    });

    test('done without the timer: the minimum applies to the confirmed '
        'minutes, and the leaf counts on the day it is confirmed', () {
      StudySession confirmedDone(int minutes) => StudySession(
        id: 'p',
        examId: 'bio',
        topicId: 'cells',
        plannedStart: DateTime(2026, 12, 3, 16),
        plannedMinutes: 30,
        status: SessionStatus.completed,
        focusedMinutes: minutes,
        confirmedAt: DateTime(2026, 12, 4, 9),
      );
      final grown = StudyProgress.leavesForExam(
        [confirmedDone(25)],
        'bio',
        now,
      );
      expect(grown.total, 1);
      expect(grown.today, 1);
      expect(leaves([confirmedDone(10)]), 0);
    });

    test('one session never grows two leaves, even when it arrives twice '
        '(retry, reopening or sync)', () {
      final first = done('same', 30);
      final again = done('same', 30);
      expect(leaves([first, again]), 1);
      expect(StudyProgress.creditedForExam([first, again], 'bio'), 30);
    });

    test('leaves grown today are counted separately', () {
      final yesterday = StudySession(
        id: 'y',
        examId: 'bio',
        topicId: 'cells',
        plannedStart: DateTime(2026, 12, 3, 16),
        plannedMinutes: 30,
        status: SessionStatus.completed,
        focusedMinutes: 30,
        endedAt: DateTime(2026, 12, 3, 16, 30),
      );
      final grown = StudyProgress.leavesForExam(
        [yesterday, done('t', 20)],
        'bio',
        now,
      );
      expect(grown.total, 2);
      expect(grown.today, 1);
    });

    test("another exam's sessions grow its own tree, not this one", () {
      final other = session(
        'algebra',
        SessionStatus.completed,
        focused: 30,
        examId: 'math',
      );
      expect(leaves([other]), 0);
    });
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

  group('preparation and daily minutes (H9, PRG-01)', () {
    test('"X% prepared" rounds down, stops at 100 and needs an estimate', () {
      expect(StudyProgress.preparedPercent(0, 180), 0);
      expect(StudyProgress.preparedPercent(103, 180), 57);
      expect(StudyProgress.preparedPercent(179, 180), 99);
      expect(StudyProgress.preparedPercent(240, 180), 100);
      expect(StudyProgress.preparedPercent(30, 0), isNull);
    });

    test('credited minutes count on the day the session was started', () {
      StudySession on(
        String id,
        DateTime planned,
        SessionStatus status, {
        int? focused,
        DateTime? started,
      }) => StudySession(
        id: id,
        examId: 'bio',
        topicId: 'cells',
        plannedStart: planned,
        plannedMinutes: 30,
        status: status,
        focusedMinutes: focused,
        startedAt: started,
      );

      final byDay = StudyProgress.creditedByDay([
        on(
          'a',
          DateTime(2026, 12, 1, 16),
          SessionStatus.completed,
          focused: 30,
          started: DateTime(2026, 12, 1, 16),
        ),
        // Started a day early: it counts on the day it was studied.
        on(
          'b',
          DateTime(2026, 12, 3, 16),
          SessionStatus.partial,
          focused: 20,
          started: DateTime(2026, 12, 2, 19),
        ),
        // Confirmed done without the timer: its planned day.
        on(
          'c',
          DateTime(2026, 12, 2, 16),
          SessionStatus.completed,
          focused: 25,
        ),
        // Never credited.
        on('d', DateTime(2026, 12, 2, 17), SessionStatus.missed),
        on(
          'e',
          DateTime(2026, 12, 2, 18),
          SessionStatus.interrupted,
          focused: 10,
        ),
        // The same session twice (a sync) counts once.
        on(
          'a',
          DateTime(2026, 12, 1, 16),
          SessionStatus.completed,
          focused: 30,
          started: DateTime(2026, 12, 1, 16),
        ),
      ]);
      expect(byDay, {DateTime(2026, 12, 1): 30, DateTime(2026, 12, 2): 45});
    });
  });

  group('leaves per topic and per week (M23)', () {
    StudySession done(
      String id,
      String topicId,
      DateTime when, {
      int focused = 30,
      SessionStatus status = SessionStatus.completed,
    }) => StudySession(
      id: id,
      examId: 'bio',
      topicId: topicId,
      plannedStart: when,
      plannedMinutes: 30,
      status: status,
      focusedMinutes: focused,
      endedAt: when.add(const Duration(minutes: 30)),
    );

    final now = DateTime(2026, 12, 4, 18);
    final sessions = [
      done('a', 'cells', DateTime(2026, 11, 27, 16)), // last week
      done('b', 'cells', DateTime(2026, 12, 1, 16)),
      done('c', 'cells', DateTime(2026, 12, 4, 9)), // today
      done('d', 'cells', DateTime(2026, 12, 3, 9), focused: 10), // too short
      done(
        'e',
        'gen',
        DateTime(2026, 12, 2, 9),
        status: SessionStatus.partial,
        focused: 20,
      ), // partly done
      done('f', 'gen', DateTime(2026, 12, 2, 16)),
    ];

    test('a topic counts its own leaves and today\'s', () {
      expect(StudyProgress.leavesForTopic(sessions, 'cells', now), (
        total: 3,
        today: 1,
      ));
      expect(StudyProgress.leavesForTopic(sessions, 'gen', now), (
        total: 1,
        today: 0,
      ));
      expect(StudyProgress.leavesForTopic(sessions, 'none', now), (
        total: 0,
        today: 0,
      ));
    });

    test('leaves between two days count only that week', () {
      expect(
        StudyProgress.leavesBetween(
          sessions,
          DateTime(2026, 11, 30),
          DateTime(2026, 12, 6),
        ),
        3,
      );
    });
  });
}
