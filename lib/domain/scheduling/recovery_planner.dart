import 'package:tendra/domain/models/availability.dart';
import 'package:tendra/domain/models/date_key.dart';
import 'package:tendra/domain/models/study_session.dart';
import 'package:tendra/domain/scheduling/plan_generator.dart';

/// Tendra's recovery engine (MVP steps 10–11; DEC-001 M19, M24).
///
/// Pure Dart: no Flutter or Firebase imports. It only PROPOSES new times;
/// nothing changes until the student accepts, and saving is the
/// repository's job.
///
/// Rules it never breaks:
/// - only unfinished minutes move: a missed session's full planned length,
///   or a partly done session's planned minus focused minutes (M19). Credited
///   minutes are never moved twice (M13);
/// - leftovers of the same topic for the same exam are joined first; a total
///   under 15 minutes is planned as one 15-minute session (M18). Only the
///   minutes the student later focuses are credited;
/// - new times are free study time only, before the exam date, never on it,
///   never overlapping another session (M4, M15, M22);
/// - earliest exam first (M10);
/// - work that cannot fit is reported as waiting, never dropped (M24);
/// - finished, partly done, missed and planned sessions are never moved.

/// An exam that recovered work belongs to.
class RecoveryExam {
  const RecoveryExam({
    required this.examId,
    required this.title,
    required this.examDate,
  });

  final String examId;
  final String title;

  /// Calendar-day deadline: nothing is placed on or after this day.
  final DateTime examDate;
}

/// Unfinished work of one topic, joined from one or more sessions.
class RecoveryWork {
  const RecoveryWork({
    required this.examId,
    required this.topicId,
    required this.sourceSessionIds,
    required this.unfinishedMinutes,
  });

  final String examId;
  final String topicId;

  /// The missed or partly done sessions this work comes from, earliest
  /// first.
  final List<String> sourceSessionIds;
  final int unfinishedMinutes;
}

/// One proposed new session.
class RecoveryItem {
  const RecoveryItem({
    required this.examId,
    required this.topicId,
    required this.sourceSessionIds,
    required this.start,
    required this.plannedMinutes,
    required this.unfinishedMinutes,
  });

  final String examId;
  final String topicId;
  final List<String> sourceSessionIds;

  /// Local start time.
  final DateTime start;

  /// The planned length: at least 15 minutes (M18).
  final int plannedMinutes;

  /// The unfinished minutes this session carries. Can be less than
  /// [plannedMinutes] when a short leftover is planned as 15 minutes.
  final int unfinishedMinutes;

  DateTime get end => start.add(Duration(minutes: plannedMinutes));

  RecoveryItem movedTo(DateTime newStart) => RecoveryItem(
    examId: examId,
    topicId: topicId,
    sourceSessionIds: sourceSessionIds,
    start: newStart,
    plannedMinutes: plannedMinutes,
    unfinishedMinutes: unfinishedMinutes,
  );
}

/// Work that cannot fit before its exam yet. It keeps waiting.
class RecoveryUnfit {
  const RecoveryUnfit({
    required this.examId,
    required this.topicId,
    required this.sourceSessionIds,
    required this.unfinishedMinutes,
  });

  final String examId;
  final String topicId;
  final List<String> sourceSessionIds;
  final int unfinishedMinutes;
}

/// What the engine proposes.
class RecoveryPlan {
  const RecoveryPlan({required this.items, required this.unfit});

  /// Earliest first.
  final List<RecoveryItem> items;
  final List<RecoveryUnfit> unfit;

  /// Unfinished minutes that get new times (the "63 min" in the design).
  int get movedMinutes => items.fold(0, (sum, i) => sum + i.unfinishedMinutes);

  /// Unfinished minutes that cannot fit yet (the "30 min").
  int get unfitMinutes => unfit.fold(0, (sum, u) => sum + u.unfinishedMinutes);

  /// How many unfinished sessions get new times.
  int get movedSessionCount =>
      {for (final i in items) ...i.sourceSessionIds}.length;

  /// How many unfinished sessions cannot fit yet.
  int get unfitSessionCount =>
      {for (final u in unfit) ...u.sourceSessionIds}.length;

  bool get isEmpty => items.isEmpty && unfit.isEmpty;
}

abstract final class RecoveryPlanner {
  /// Unfinished minutes of one session (M19): a missed session's full
  /// planned length, a partly done session's planned minus focused minutes.
  /// Every other status has nothing to recover.
  static int unfinishedMinutesOf(StudySession session) {
    switch (session.status) {
      case SessionStatus.missed:
        return session.plannedMinutes;
      case SessionStatus.partial:
        final left = session.plannedMinutes - (session.focusedMinutes ?? 0);
        return left > 0 ? left : 0;
      default:
        return 0;
    }
  }

  /// The work waiting for new times, joined per exam and topic.
  ///
  /// [excludedSessionIds] are sessions left as they are after a confirmed
  /// reject (M24). [movedMinutes] are unfinished minutes per session that an
  /// accepted proposal already moved; only the rest can be proposed again.
  /// Work for an exam that is already over is left out (passed exams are
  /// never re-planned).
  static List<RecoveryWork> workFrom({
    required List<StudySession> sessions,
    required Map<String, DateTime> examDates,
    required DateTime now,
    Set<String> excludedSessionIds = const {},
    Map<String, int> movedMinutes = const {},
  }) {
    final today = DateKey.dateOnly(now);
    final sorted = [...sessions]
      ..sort((a, b) => a.plannedStart.compareTo(b.plannedStart));
    final grouped = <String, ({List<String> ids, int minutes})>{};
    final order = <String>[];
    for (final session in sorted) {
      if (excludedSessionIds.contains(session.id)) continue;
      final minutes =
          unfinishedMinutesOf(session) - (movedMinutes[session.id] ?? 0);
      if (minutes <= 0) continue;
      final examDate = examDates[session.examId];
      if (examDate == null || DateKey.dateOnly(examDate).isBefore(today)) {
        continue;
      }
      final key = '${session.examId}|${session.topicId}';
      final current = grouped[key];
      if (current == null) order.add(key);
      grouped[key] = (
        ids: [...?current?.ids, session.id],
        minutes: (current?.minutes ?? 0) + minutes,
      );
    }
    return [
      for (final key in order)
        RecoveryWork(
          examId: key.split('|').first,
          topicId: key.split('|').last,
          sourceSessionIds: grouped[key]!.ids,
          unfinishedMinutes: grouped[key]!.minutes,
        ),
    ];
  }

  /// Proposes new times for [work].
  ///
  /// Every session the student has (except superseded ones) is busy time,
  /// so nothing overlaps and nothing already planned is moved.
  static RecoveryPlan propose({
    required DateTime now,
    required List<RecoveryWork> work,
    required List<RecoveryExam> exams,
    required WeeklyAvailability weekly,
    List<AvailabilityException> exceptions = const [],
    List<StudySession> sessions = const [],
  }) {
    if (work.isEmpty) return const RecoveryPlan(items: [], unfit: []);
    final examById = {for (final exam in exams) exam.examId: exam};
    final result = PlanGenerator.generate(
      now: now,
      exams: [
        for (final exam in exams)
          PlanExam(
            examId: exam.examId,
            title: exam.title,
            examDate: exam.examDate,
            topics: [
              for (final w in work)
                if (w.examId == exam.examId)
                  PlanTopic(
                    topicId: w.topicId,
                    name: w.topicId,
                    remainingMinutes: w.unfinishedMinutes,
                  ),
            ],
          ),
      ],
      weekly: weekly,
      exceptions: exceptions,
      busy: busyFrom(sessions),
    );

    final items = <RecoveryItem>[];
    final unfit = <RecoveryUnfit>[];
    for (final w in work) {
      if (!examById.containsKey(w.examId)) {
        unfit.add(_unfit(w, w.unfinishedMinutes));
        continue;
      }
      var left = w.unfinishedMinutes;
      final placed = result.sessions.where(
        (s) => s.examId == w.examId && s.topicId == w.topicId,
      );
      for (final session in placed) {
        final carried = session.minutes < left ? session.minutes : left;
        items.add(
          RecoveryItem(
            examId: w.examId,
            topicId: w.topicId,
            sourceSessionIds: w.sourceSessionIds,
            start: session.start,
            plannedMinutes: session.minutes,
            unfinishedMinutes: carried,
          ),
        );
        left -= carried;
      }
      // Whatever did not get a time keeps waiting, never dropped (M24).
      if (left > 0) unfit.add(_unfit(w, left));
    }
    items.sort((a, b) => a.start.compareTo(b.start));
    return RecoveryPlan(items: items, unfit: unfit);
  }

  /// The indexes of [items] whose time is no longer valid (M24, checked when
  /// Accept is tapped): in the past, outside that day's study times, on or
  /// after the exam date, or overlapping another session or another item.
  static List<int> invalidItems({
    required DateTime now,
    required List<RecoveryItem> items,
    required Map<String, DateTime> examDates,
    required WeeklyAvailability weekly,
    List<AvailabilityException> exceptions = const [],
    List<StudySession> sessions = const [],
  }) {
    final busy = busyFrom(sessions);
    final invalid = <int>[];
    for (var i = 0; i < items.length; i++) {
      final item = items[i];
      final day = DateKey.dateOnly(item.start);
      final examDate = examDates[item.examId];
      final start = item.start.hour * 60 + item.start.minute;
      final end = start + item.plannedMinutes;
      final valid =
          !item.start.isBefore(now) &&
          examDate != null &&
          day.isBefore(DateKey.dateOnly(examDate)) &&
          windowsOnDate(
            day,
            weekly,
            exceptions,
          ).any((w) => w.start <= start && end <= w.end) &&
          !busy.any((b) => _overlaps(item.start, item.end, b.start, b.end)) &&
          !items.indexed.any(
            (other) =>
                other.$1 != i &&
                _overlaps(item.start, item.end, other.$2.start, other.$2.end),
          );
      if (!valid) invalid.add(i);
    }
    return invalid;
  }

  /// Other free start times for [items] at [index], for "Change" (M19's
  /// "choose an alternative available slot"). Earliest first, before the
  /// exam date, never overlapping a session or another item. The item's
  /// current time is left out.
  static List<DateTime> alternativeStarts({
    required DateTime now,
    required List<RecoveryItem> items,
    required int index,
    required DateTime examDate,
    required WeeklyAvailability weekly,
    List<AvailabilityException> exceptions = const [],
    List<StudySession> sessions = const [],
    int limit = 6,
  }) {
    final item = items[index];
    final busy = [
      ...busyFrom(sessions),
      for (final other in items.indexed)
        if (other.$1 != index) BusyTime(other.$2.start, other.$2.end),
    ];
    final starts = <DateTime>[];
    final examDay = DateKey.dateOnly(examDate);
    for (
      var day = DateKey.dateOnly(now);
      day.isBefore(examDay) && starts.length < limit;
      day = DateTime(day.year, day.month, day.day + 1)
    ) {
      final free = PlanGenerator.freeWindows(
        day: day,
        now: now,
        weekly: weekly,
        exceptions: exceptions,
        busy: busy,
      );
      for (final gap in free) {
        if (gap.minutes < item.plannedMinutes) continue;
        final start = day.add(Duration(minutes: gap.start));
        if (start == item.start) continue;
        starts.add(start);
        if (starts.length >= limit) break;
      }
    }
    return starts;
  }

  /// Time taken by the student's sessions. Superseded sessions no longer
  /// take time.
  static List<BusyTime> busyFrom(List<StudySession> sessions) => [
    for (final s in sessions)
      if (s.status != SessionStatus.superseded)
        BusyTime(
          s.plannedStart,
          s.plannedStart.add(Duration(minutes: s.plannedMinutes)),
        ),
  ];

  static RecoveryUnfit _unfit(RecoveryWork w, int minutes) => RecoveryUnfit(
    examId: w.examId,
    topicId: w.topicId,
    sourceSessionIds: w.sourceSessionIds,
    unfinishedMinutes: minutes,
  );

  static bool _overlaps(DateTime a1, DateTime a2, DateTime b1, DateTime b2) =>
      a1.isBefore(b2) && b1.isBefore(a2);
}
