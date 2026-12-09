import 'package:flutter_test/flutter_test.dart';
import 'package:tendra/domain/models/availability.dart';
import 'package:tendra/domain/models/date_key.dart';
import 'package:tendra/domain/scheduling/plan_generator.dart';

/// The plan engine's rules (CLAUDE.md §3, DEC-001 M4, M10, M15, M17, M18,
/// M22). Every scheduling rule has a test here.
void main() {
  // Friday 4 December 2026, 9:00 AM.
  final friday9am = DateTime(2026, 12, 4, 9);

  // Weekdays 4:00–6:00 PM, Saturday 9:00–11:00 AM, Sunday off.
  final weekly = WeeklyAvailability({
    for (var day = DateTime.monday; day <= DateTime.friday; day++)
      day: [const TimeWindow.hm(16, 0, 18, 0)],
    DateTime.saturday: [const TimeWindow.hm(9, 0, 11, 0)],
  });

  PlanExam biology(DateTime date, List<PlanTopic> topics) =>
      PlanExam(examId: 'bio', title: 'Biology', examDate: date, topics: topics);

  PlanTopic topic(String id, int minutes) =>
      PlanTopic(topicId: id, name: id, remainingMinutes: minutes);

  String hhmm(DateTime time) =>
      '${time.hour.toString().padLeft(2, '0')}:'
      '${time.minute.toString().padLeft(2, '0')}';

  /// The non-negotiable rules, checked on any result.
  void expectRulesKept(
    PlanResult result, {
    required DateTime now,
    required Map<String, DateTime> examDates,
    List<AvailabilityException> exceptions = const [],
    List<BusyTime> busy = const [],
  }) {
    final sessions = result.sessions;
    for (final session in sessions) {
      final day = DateKey.dateOnly(session.start);
      // Never on or after the exam date.
      expect(
        day.isBefore(examDates[session.examId]!),
        isTrue,
        reason: 'session on or after its exam date',
      );
      // Never in the past.
      expect(session.start.isBefore(now), isFalse, reason: 'in the past');
      // Always inside one of that date's study times.
      final start = session.start.hour * 60 + session.start.minute;
      final end = start + session.minutes;
      final windows = windowsOnDate(day, weekly, exceptions);
      expect(
        windows.any((w) => w.start <= start && end <= w.end),
        isTrue,
        reason: 'outside study times',
      );
      // Never overlapping busy time.
      for (final taken in busy) {
        expect(
          session.start.isBefore(taken.end) &&
              taken.start.isBefore(session.end),
          isFalse,
          reason: 'overlaps kept time',
        );
      }
      // Session lengths stay within 15–90 minutes (M18).
      expect(session.minutes, inInclusiveRange(15, 90));
    }
    // No two sessions overlap.
    for (var i = 1; i < sessions.length; i++) {
      expect(
        sessions[i].start.isBefore(sessions[i - 1].end),
        isFalse,
        reason: 'sessions overlap',
      );
    }
  }

  group('splitting a topic into sessions (M18)', () {
    test('30-minute sessions, with short remainders handled', () {
      expect(PlanGenerator.splitIntoSessions(0), isEmpty);
      expect(PlanGenerator.splitIntoSessions(10), [15]);
      expect(PlanGenerator.splitIntoSessions(30), [30]);
      expect(PlanGenerator.splitIntoSessions(40), [40]); // 10 joins
      expect(PlanGenerator.splitIntoSessions(50), [30, 20]);
      expect(PlanGenerator.splitIntoSessions(75), [30, 30, 15]);
      expect(PlanGenerator.splitIntoSessions(90), [30, 30, 30]);
    });

    test('never loses or invents more than the 15-minute minimum', () {
      for (var minutes = 15; minutes <= 600; minutes++) {
        final pieces = PlanGenerator.splitIntoSessions(minutes);
        expect(pieces.fold(0, (a, b) => a + b), minutes);
        expect(pieces.every((p) => p >= 15 && p <= 44), isTrue);
      }
    });
  });

  test('fills the earliest study times, topics taking turns', () {
    final result = PlanGenerator.generate(
      now: friday9am,
      exams: [
        biology(DateTime(2026, 12, 9), [topic('cells', 90), topic('gen', 60)]),
      ],
      weekly: weekly,
    );

    expect(result.fitsAll, isTrue);
    expect(result.plannedMinutes, 150);
    expect(
      [
        for (final s in result.sessions)
          '${s.topicId} ${s.start.day} ${hhmm(s.start)}',
      ],
      [
        'cells 4 16:00',
        'gen 4 16:30',
        'cells 4 17:00',
        'gen 4 17:30',
        'cells 5 09:00', // the third Cells session moves to Saturday
      ],
    );
    expectRulesKept(
      result,
      now: friday9am,
      examDates: {'bio': DateTime(2026, 12, 9)},
    );
  });

  test('never plans more than two sessions of one topic on a day', () {
    final result = PlanGenerator.generate(
      now: friday9am,
      exams: [
        biology(DateTime(2026, 12, 9), [topic('cells', 300)]),
      ],
      weekly: weekly,
    );
    final perDay = <int, int>{};
    for (final s in result.sessions) {
      perDay[s.start.day] = (perDay[s.start.day] ?? 0) + 1;
    }
    expect(perDay.values.every((count) => count <= 2), isTrue);
  });

  test('never plans on or after the exam date, and reports what did not '
      'fit', () {
    // Exam on Saturday: only Friday is available, and only two Cells
    // sessions may go on one day.
    final result = PlanGenerator.generate(
      now: friday9am,
      exams: [
        biology(DateTime(2026, 12, 5), [topic('cells', 120)]),
      ],
      weekly: weekly,
    );

    expect(result.sessions.map((s) => s.start.day), [4, 4]);
    expect(result.fitsAll, isFalse);
    expect(result.unfit.single.topicId, 'cells');
    expect(result.unfit.single.minutes, 60);
    expectRulesKept(
      result,
      now: friday9am,
      examDates: {'bio': DateTime(2026, 12, 5)},
    );
  });

  test('starts after now on today, at the next 5-minute mark', () {
    final now = DateTime(2026, 12, 4, 16, 37);
    final result = PlanGenerator.generate(
      now: now,
      exams: [
        biology(DateTime(2026, 12, 9), [topic('cells', 90), topic('gen', 60)]),
      ],
      weekly: weekly,
    );

    expect(hhmm(result.sessions.first.start), '16:40');
    expect(result.sessions[1].start.day, 4);
    expect(hhmm(result.sessions[1].start), '17:10');
    // 17:40–18:00 is only 20 minutes: the next session waits for Saturday.
    expect(result.sessions[2].start.day, 5);
    expectRulesKept(
      result,
      now: now,
      examDates: {'bio': DateTime(2026, 12, 9)},
    );
  });

  test('a day off (date change) is skipped', () {
    final dayOff = [AvailabilityException(date: DateTime(2026, 12, 4))];
    final result = PlanGenerator.generate(
      now: friday9am,
      exams: [
        biology(DateTime(2026, 12, 9), [topic('cells', 30)]),
      ],
      weekly: weekly,
      exceptions: dayOff,
    );

    expect(result.sessions.single.start, DateTime(2026, 12, 5, 9));
    expectRulesKept(
      result,
      now: friday9am,
      examDates: {'bio': DateTime(2026, 12, 9)},
      exceptions: dayOff,
    );
  });

  test('kept sessions are never moved or overlapped (M17)', () {
    final finished = [
      BusyTime(DateTime(2026, 12, 4, 16), DateTime(2026, 12, 4, 16, 30)),
    ];
    final result = PlanGenerator.generate(
      now: friday9am,
      exams: [
        biology(DateTime(2026, 12, 9), [topic('cells', 30)]),
      ],
      weekly: weekly,
      busy: finished,
    );

    expect(result.sessions.single.start, DateTime(2026, 12, 4, 16, 30));
    expectRulesKept(
      result,
      now: friday9am,
      examDates: {'bio': DateTime(2026, 12, 9)},
      busy: finished,
    );
  });

  test('the earliest exam is planned first (M10)', () {
    final result = PlanGenerator.generate(
      now: friday9am,
      exams: [
        PlanExam(
          examId: 'later',
          title: 'Later',
          examDate: DateTime(2026, 12, 7),
          topics: [topic('a', 60)],
        ),
        PlanExam(
          examId: 'sooner',
          title: 'Sooner',
          examDate: DateTime(2026, 12, 5),
          topics: [topic('b', 60)],
        ),
      ],
      weekly: weekly,
    );

    expect(
      [for (final s in result.sessions) '${s.examId} ${hhmm(s.start)}'],
      ['sooner 16:00', 'sooner 16:30', 'later 17:00', 'later 17:30'],
    );
    expectRulesKept(
      result,
      now: friday9am,
      examDates: {
        'sooner': DateTime(2026, 12, 5),
        'later': DateTime(2026, 12, 7),
      },
    );
  });

  test('exams today or in the past are not planned', () {
    final result = PlanGenerator.generate(
      now: friday9am,
      exams: [
        biology(DateTime(2026, 12, 4), [topic('cells', 30)]),
      ],
      weekly: weekly,
    );
    expect(result.sessions, isEmpty);
    expect(result.unfit, isEmpty);
  });

  test('with no study times, everything is reported as not fitting', () {
    final result = PlanGenerator.generate(
      now: friday9am,
      exams: [
        biology(DateTime(2026, 12, 9), [topic('cells', 60)]),
      ],
      weekly: WeeklyAvailability.empty,
    );
    expect(result.sessions, isEmpty);
    expect(result.unfitMinutes, 60);
  });

  test('topics with nothing left are not planned', () {
    final result = PlanGenerator.generate(
      now: friday9am,
      exams: [
        biology(DateTime(2026, 12, 9), [topic('done', 0)]),
      ],
      weekly: weekly,
    );
    expect(result.sessions, isEmpty);
    expect(result.fitsAll, isTrue);
  });

  test('a busy week stays within the rules', () {
    // Several exams and topics competing for little time.
    final now = DateTime(2026, 12, 4, 17, 12);
    final exams = [
      PlanExam(
        examId: 'chem',
        title: 'Chemistry',
        examDate: DateTime(2026, 12, 8),
        topics: [topic('acids', 100), topic('bonds', 75)],
      ),
      biology(DateTime(2026, 12, 10), [
        topic('cells', 140),
        topic('gen', 47),
        topic('eco', 10),
      ]),
    ];
    final busy = [
      BusyTime(DateTime(2026, 12, 7, 16, 30), DateTime(2026, 12, 7, 17)),
    ];
    final result = PlanGenerator.generate(
      now: now,
      exams: exams,
      weekly: weekly,
      busy: busy,
    );

    expectRulesKept(
      result,
      now: now,
      examDates: {'chem': DateTime(2026, 12, 8), 'bio': DateTime(2026, 12, 10)},
      busy: busy,
    );
    // Nothing is lost: planned plus not-fitting equals all the work
    // (the 10-minute topic becomes one 15-minute session).
    expect(
      result.plannedMinutes + result.unfitMinutes,
      100 + 75 + 140 + 47 + 15,
    );
  });
}
