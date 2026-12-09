import 'package:flutter_test/flutter_test.dart';
import 'package:tendra/domain/models/availability.dart';
import 'package:tendra/domain/models/date_key.dart';
import 'package:tendra/domain/models/study_session.dart';
import 'package:tendra/domain/scheduling/recovery_planner.dart';

/// The recovery engine's rules (DEC-001 M19, M24, with M4, M10, M13, M15,
/// M18, M22). Every rule has a test here.
///
/// "Now" is Wednesday 9 December 2026, 8:00 PM, so today's study time has
/// passed. Study times: weekdays 4:00–6:00 PM.
void main() {
  final now = DateTime(2026, 12, 9, 20);
  final weekly = WeeklyAvailability({
    for (var day = DateTime.monday; day <= DateTime.friday; day++)
      day: [const TimeWindow.hm(16, 0, 18, 0)],
  });
  final biologyDate = DateTime(2026, 12, 12); // Saturday
  final quizDate = DateTime(2026, 12, 10); // Thursday, tomorrow
  final exams = [
    RecoveryExam(examId: 'bio', title: 'Biology', examDate: biologyDate),
    RecoveryExam(examId: 'earth', title: 'Earth Science', examDate: quizDate),
  ];
  final examDates = {for (final e in exams) e.examId: e.examDate};

  StudySession session(
    String id,
    String topicId,
    DateTime start, {
    String examId = 'bio',
    SessionStatus status = SessionStatus.planned,
    int planned = 30,
    int? focused,
  }) => StudySession(
    id: id,
    examId: examId,
    topicId: topicId,
    plannedStart: start,
    plannedMinutes: planned,
    status: status,
    planId: 'plan-1',
    focusedMinutes: focused,
  );

  // The design's sample (Figma A1): unfinished work from Mon 7 and Tue 8.
  final cellMissed = session(
    'cell',
    'cells',
    DateTime(2026, 12, 7, 16),
    status: SessionStatus.missed,
    focused: 0,
  );
  final quizMissed = session(
    'plate',
    'plates',
    DateTime(2026, 12, 7, 16, 30),
    examId: 'earth',
    status: SessionStatus.missed,
    focused: 0,
  );
  final genPartial = session(
    'gen',
    'genetics',
    DateTime(2026, 12, 8, 16, 30),
    status: SessionStatus.partial,
    focused: 10,
  );
  final photo1 = session(
    'photo1',
    'photo',
    DateTime(2026, 12, 8, 17),
    status: SessionStatus.partial,
    focused: 22,
  );
  final photo2 = session(
    'photo2',
    'photo',
    DateTime(2026, 12, 8, 17, 30),
    status: SessionStatus.partial,
    focused: 25,
  );
  final unfinished = [cellMissed, quizMissed, genPartial, photo1, photo2];

  // Already planned: Thursday 5:00–5:30 PM, Friday 4:30–6:00 PM.
  final planned = [
    session('eco', 'ecology', DateTime(2026, 12, 10, 17)),
    session('f1', 'ecology', DateTime(2026, 12, 11, 16, 30)),
    session('f2', 'evolution', DateTime(2026, 12, 11, 17)),
    session('f3', 'cells', DateTime(2026, 12, 11, 17, 30)),
  ];
  final all = [...unfinished, ...planned];

  RecoveryPlan proposeAll() => RecoveryPlanner.propose(
    now: now,
    work: RecoveryPlanner.workFrom(
      sessions: all,
      examDates: examDates,
      now: now,
    ),
    exams: exams,
    weekly: weekly,
    sessions: all,
  );

  /// The non-negotiable rules, checked on any proposal.
  void expectRulesKept(RecoveryPlan plan) {
    final invalid = RecoveryPlanner.invalidItems(
      now: now,
      items: plan.items,
      examDates: examDates,
      weekly: weekly,
      sessions: all,
    );
    expect(invalid, isEmpty, reason: 'a proposed time breaks a rule');
    for (final item in plan.items) {
      expect(
        DateKey.dateOnly(item.start).isBefore(examDates[item.examId]!),
        isTrue,
        reason: 'on or after the exam date',
      );
      expect(item.plannedMinutes, greaterThanOrEqualTo(15));
    }
  }

  group('unfinished minutes (M19)', () {
    test('missed: the full planned length', () {
      expect(RecoveryPlanner.unfinishedMinutesOf(cellMissed), 30);
    });

    test('partly done: planned minus focused, never below zero', () {
      expect(RecoveryPlanner.unfinishedMinutesOf(genPartial), 20);
      final over = session(
        'o',
        'x',
        DateTime(2026, 12, 8, 16),
        status: SessionStatus.partial,
        focused: 40,
      );
      expect(RecoveryPlanner.unfinishedMinutesOf(over), 0);
    });

    test('done, planned, interrupted and superseded have nothing to move', () {
      for (final status in [
        SessionStatus.completed,
        SessionStatus.planned,
        SessionStatus.interrupted,
        SessionStatus.superseded,
        SessionStatus.inProgress,
      ]) {
        final s = session(
          's',
          'x',
          DateTime(2026, 12, 8, 16),
          status: status,
          focused: 5,
        );
        expect(RecoveryPlanner.unfinishedMinutesOf(s), 0, reason: '$status');
      }
    });
  });

  group('work waiting for new times', () {
    final work = RecoveryPlanner.workFrom(
      sessions: all,
      examDates: examDates,
      now: now,
    );

    test('same-topic leftovers are joined first (8 + 5 = 13)', () {
      final photo = work.singleWhere((w) => w.topicId == 'photo');
      expect(photo.unfinishedMinutes, 13);
      expect(photo.sourceSessionIds, ['photo1', 'photo2']);
    });

    test('the design sample adds up: 93 minutes from 5 sessions', () {
      expect(work.fold(0, (sum, w) => sum + w.unfinishedMinutes), 93);
      expect(work.expand((w) => w.sourceSessionIds).length, 5);
    });

    test('handled sessions are left out (accepted or rejected, M24)', () {
      final left = RecoveryPlanner.workFrom(
        sessions: all,
        examDates: examDates,
        now: now,
        excludedSessionIds: {'cell', 'photo1'},
      );
      expect(left.any((w) => w.topicId == 'cells'), isFalse);
      expect(
        left.singleWhere((w) => w.topicId == 'photo').unfinishedMinutes,
        5,
      );
    });

    test('work for an exam that is already over is never re-planned', () {
      final left = RecoveryPlanner.workFrom(
        sessions: all,
        examDates: {'bio': biologyDate, 'earth': DateTime(2026, 12, 8)},
        now: now,
      );
      expect(left.any((w) => w.examId == 'earth'), isFalse);
    });
  });

  group('the proposal', () {
    test('moves 63 minutes from 4 sessions; 30 minutes from 1 cannot fit '
        '(the design sample)', () {
      final plan = proposeAll();
      expect(plan.movedMinutes, 63);
      expect(plan.movedSessionCount, 4);
      expect(plan.unfitMinutes, 30);
      expect(plan.unfitSessionCount, 1);
      // The two Photosynthesis leftovers make one new session: 3 in all.
      expect(plan.items, hasLength(3));
      expectRulesKept(plan);
    });

    test('a joined leftover under 15 minutes is planned as 15, but carries '
        'only its 13 unfinished minutes', () {
      final photo = proposeAll().items.singleWhere((i) => i.topicId == 'photo');
      expect(photo.plannedMinutes, 15);
      expect(photo.unfinishedMinutes, 13);
    });

    test('nothing lands on the exam date or overlaps a planned session', () {
      final plan = proposeAll();
      for (final item in plan.items) {
        for (final p in planned) {
          final pEnd = p.plannedStart.add(Duration(minutes: p.plannedMinutes));
          expect(
            item.start.isBefore(pEnd) && p.plannedStart.isBefore(item.end),
            isFalse,
            reason: '${item.topicId} overlaps ${p.id}',
          );
        }
      }
      expectRulesKept(plan);
    });

    test('work that cannot fit before its exam keeps waiting with all its '
        'minutes, never dropped', () {
      final plan = proposeAll();
      final waiting = plan.unfit.single;
      expect(waiting.topicId, 'plates');
      expect(waiting.unfinishedMinutes, 30);
      expect(waiting.sourceSessionIds, ['plate']);
      expect(plan.movedMinutes + plan.unfitMinutes, 93);
    });

    test('earliest exam first: its work gets the earliest free time', () {
      final later = RecoveryExam(
        examId: 'chem',
        title: 'Chemistry',
        examDate: DateTime(2026, 12, 18),
      );
      final chem = session(
        'chem1',
        'acids',
        DateTime(2026, 12, 8, 16),
        examId: 'chem',
        status: SessionStatus.missed,
        focused: 0,
      );
      final sessions = [cellMissed, chem];
      final plan = RecoveryPlanner.propose(
        now: now,
        work: RecoveryPlanner.workFrom(
          sessions: sessions,
          examDates: {'bio': biologyDate, 'chem': later.examDate},
          now: now,
        ),
        exams: [exams.first, later],
        weekly: weekly,
        sessions: sessions,
      );
      final bio = plan.items.singleWhere((i) => i.examId == 'bio');
      final chemItem = plan.items.singleWhere((i) => i.examId == 'chem');
      expect(bio.start.isBefore(chemItem.start), isTrue);
    });

    test('nothing to recover gives an empty proposal', () {
      final plan = RecoveryPlanner.propose(
        now: now,
        work: const [],
        exams: exams,
        weekly: weekly,
      );
      expect(plan.isEmpty, isTrue);
    });
  });

  group('checking again when Accept is tapped (M24)', () {
    test('a time is invalid once another session takes it', () {
      final plan = proposeAll();
      final first = plan.items.first;
      final taken = session('new', 'other', first.start);
      final invalid = RecoveryPlanner.invalidItems(
        now: now,
        items: plan.items,
        examDates: examDates,
        weekly: weekly,
        sessions: [...all, taken],
      );
      expect(invalid, [0]);
    });

    test('a time is invalid once study times change', () {
      final plan = proposeAll();
      final noThursday = WeeklyAvailability({
        DateTime.friday: [const TimeWindow.hm(16, 0, 18, 0)],
      });
      final invalid = RecoveryPlanner.invalidItems(
        now: now,
        items: plan.items,
        examDates: examDates,
        weekly: noThursday,
        sessions: all,
      );
      final thursday = [
        for (final (i, item) in plan.items.indexed)
          if (item.start.weekday == DateTime.thursday) i,
      ];
      expect(thursday, isNotEmpty);
      expect(invalid, containsAll(thursday));
    });

    test('a time is invalid once it has passed', () {
      final plan = proposeAll();
      final invalid = RecoveryPlanner.invalidItems(
        now: DateTime(2026, 12, 11, 23),
        items: plan.items,
        examDates: examDates,
        weekly: weekly,
        sessions: all,
      );
      expect(invalid, hasLength(plan.items.length));
    });

    test('two proposed sessions at the same time are invalid', () {
      final plan = proposeAll();
      final clash = [plan.items[0], plan.items[1].movedTo(plan.items[0].start)];
      final invalid = RecoveryPlanner.invalidItems(
        now: now,
        items: clash,
        examDates: examDates,
        weekly: weekly,
        sessions: all,
      );
      expect(invalid, [0, 1]);
    });
  });

  group('choosing another time ("Change")', () {
    test('offers only free times before the exam that fit the session and '
        'do not overlap anything', () {
      final plan = proposeAll();
      final starts = RecoveryPlanner.alternativeStarts(
        now: now,
        items: plan.items,
        index: 0,
        examDate: biologyDate,
        weekly: weekly,
        sessions: all,
      );
      expect(starts, isNotEmpty);
      for (final start in starts) {
        final moved = [
          for (final (i, item) in plan.items.indexed)
            i == 0 ? item.movedTo(start) : item,
        ];
        expect(
          RecoveryPlanner.invalidItems(
            now: now,
            items: moved,
            examDates: examDates,
            weekly: weekly,
            sessions: all,
          ),
          isEmpty,
          reason: 'offered $start is not valid',
        );
        expect(start, isNot(plan.items[0].start));
      }
    });
  });
}
