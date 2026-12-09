import 'package:tendra/data/repositories/availability_repository.dart';
import 'package:tendra/data/repositories/exam_repository.dart';
import 'package:tendra/data/repositories/session_repository.dart';
import 'package:tendra/data/repositories/topic_repository.dart';
import 'package:tendra/domain/models/availability.dart';
import 'package:tendra/domain/models/date_key.dart';
import 'package:tendra/domain/models/exam.dart';
import 'package:tendra/domain/models/study_session.dart';
import 'package:tendra/domain/models/topic.dart';
import 'package:tendra/domain/scheduling/plan_generator.dart';

/// Fills an EMPTY account with demo data for the class presentation
/// (owner request, 10 Dec 2026). Debug and profile builds only.
///
/// Everything goes through the normal repositories, so every write passes
/// the same Firestore rules as the app: past sessions are created as
/// planned, then started and finished (or confirmed missed) with past
/// times, exactly as a real week of study would leave them.
///
/// Dates are worked out from [now], so the demo is fresh whenever it is
/// loaded:
/// - Biology Unit Test in 8 days, Chemistry Quiz in 13 days.
/// - Study times: weekdays 4:00–6:00 PM, Saturday 9:00–11:00 AM, and one
///   day off in 5 days.
/// - The past week: five finished sessions (five leaves), one partly
///   done, one missed, one interrupted, and one whose time passed without
///   the timer. Cell Structure is marked complete.
/// - No upcoming sessions: generating the plan is part of the demo.
class DemoDataSeeder {
  DemoDataSeeder({
    required this.exams,
    required this.topics,
    required this.availability,
    required this.sessions,
    required this.now,
  });

  final ExamRepository exams;
  final TopicRepository topics;
  final AvailabilityRepository availability;
  final SessionRepository sessions;
  final DateTime now;

  /// Thrown when the account already has exams: demo data is only added
  /// to an empty account, never mixed with real data.
  static const notEmptyMessage =
      'This account already has exams. Sign up with a new account for the '
      'demo, then load the demo data there.';

  Future<void> seed() async {
    final existing = await exams.watchExams().first;
    if (existing.isNotEmpty) throw StateError(notEmptyMessage);

    final today = DateKey.dateOnly(now);
    DateTime day(int offset) =>
        DateTime(today.year, today.month, today.day + offset);

    // Exams.
    final bio = (await exams.createExam(
      ExamInput(
        title: 'Biology Unit Test',
        subject: 'Biology',
        examDate: day(8),
        notes: 'Chapters 3 to 5.',
      ),
    )).id;
    final chem = (await exams.createExam(
      ExamInput(
        title: 'Chemistry Quiz',
        subject: 'Chemistry',
        examDate: day(13),
      ),
    )).id;

    // Topics.
    Future<String> topic(
      String examId,
      String name,
      int minutes, {
      TopicConfidence? confidence,
      String note = '',
    }) async => (await topics.createTopic(
      examId,
      TopicInput(
        name: name,
        estimatedMinutes: minutes,
        confidence: confidence,
        note: note,
      ),
    )).id;

    final cells = await topic(
      bio,
      'Cell Structure',
      90,
      confidence: TopicConfidence.high,
    );
    final division = await topic(
      bio,
      'Cell Division',
      120,
      confidence: TopicConfidence.medium,
      note: 'Mitosis vs meiosis diagrams.',
    );
    final genetics = await topic(bio, 'Genetics', 150);
    final stoich = await topic(
      chem,
      'Stoichiometry',
      120,
      confidence: TopicConfidence.low,
      note: 'Practise limiting reagent problems.',
    );
    final mole = await topic(
      chem,
      'Mole Concept',
      90,
      confidence: TopicConfidence.medium,
    );

    // Study times, and one day off.
    await availability.save(
      weekly: WeeklyAvailability({
        for (var d = DateTime.monday; d <= DateTime.friday; d++)
          d: [const TimeWindow.hm(16, 0, 18, 0)],
        DateTime.saturday: [const TimeWindow.hm(9, 0, 11, 0)],
      }),
      exceptions: [AvailabilityException(date: day(5))],
      removedExceptionKeys: const [],
    );

    // The past week: the last six study days before today (Sundays have
    // no study time). Oldest first.
    final studyDays = <DateTime>[];
    for (var offset = -1; studyDays.length < 6; offset--) {
      final d = day(offset);
      if (d.weekday != DateTime.sunday) studyDays.insert(0, d);
    }
    DateTime at(DateTime d, int slot) => d.weekday == DateTime.saturday
        ? DateTime(d.year, d.month, d.day, 9, slot == 0 ? 0 : 45)
        : DateTime(d.year, d.month, d.day, 16, slot == 0 ? 0 : 45);

    final past = <_PastSession>[
      _PastSession(
        bio,
        cells,
        at(studyDays[0], 0),
        const _Outcome.finished(30),
      ),
      _PastSession(
        bio,
        cells,
        at(studyDays[1], 0),
        const _Outcome.finished(30),
      ),
      _PastSession(
        bio,
        cells,
        at(studyDays[2], 0),
        const _Outcome.finished(30),
      ),
      _PastSession(
        bio,
        division,
        at(studyDays[2], 1),
        const _Outcome.finished(25),
      ),
      _PastSession(
        chem,
        stoich,
        at(studyDays[3], 0),
        const _Outcome.endedEarly(15),
      ),
      _PastSession(bio, genetics, at(studyDays[3], 1), _Outcome.missed),
      _PastSession(
        chem,
        mole,
        at(studyDays[4], 0),
        const _Outcome.finished(30),
      ),
      _PastSession(bio, division, at(studyDays[4], 1), _Outcome.interrupted),
      _PastSession(bio, genetics, at(studyDays[5], 0), _Outcome.leftPlanned),
    ];

    await sessions.savePlan(
      scope: 'all',
      sessions: [
        for (final p in past)
          PlannedSession(
            examId: p.examId,
            topicId: p.topicId,
            start: p.start,
            minutes: 30,
          ),
      ],
      replacedSessionIds: const [],
    );

    // Find each saved session, then play out what happened to it.
    final saved = await sessions.watchSessions().first;
    for (final p in past) {
      final s = saved.firstWhere(
        (s) => s.topicId == p.topicId && s.plannedStart == p.start,
      );
      final o = p.outcome;
      switch (o.kind) {
        case _Kind.finished || _Kind.endedEarly:
          await sessions.startSession(s.id, p.start);
          await sessions.endSession(
            s.id,
            status: o.kind == _Kind.finished
                ? SessionStatus.completed
                : SessionStatus.partial,
            focusedMinutes: o.minutes,
            at: p.start.add(Duration(minutes: o.minutes)),
          );
        case _Kind.missed:
          await sessions.confirmPassed(
            s.id,
            status: SessionStatus.missed,
            focusedMinutes: 0,
            at: now,
          );
        case _Kind.interrupted:
          await sessions.startSession(s.id, p.start);
          await sessions.markInterrupted(
            s.id,
            p.start.add(const Duration(minutes: 12)),
          );
        case _Kind.leftPlanned:
          break;
      }
    }

    // The student marked Cell Structure complete after its third session.
    await topics.setCompletion(bio, cells, complete: true);
  }
}

enum _Kind { finished, endedEarly, missed, interrupted, leftPlanned }

class _Outcome {
  const _Outcome(this.kind, this.minutes);
  const _Outcome.finished(int minutes) : this(_Kind.finished, minutes);
  const _Outcome.endedEarly(int minutes) : this(_Kind.endedEarly, minutes);

  static const missed = _Outcome(_Kind.missed, 0);
  static const interrupted = _Outcome(_Kind.interrupted, 0);
  static const leftPlanned = _Outcome(_Kind.leftPlanned, 0);

  final _Kind kind;
  final int minutes;
}

class _PastSession {
  const _PastSession(this.examId, this.topicId, this.start, this.outcome);

  final String examId;
  final String topicId;
  final DateTime start;
  final _Outcome outcome;
}
