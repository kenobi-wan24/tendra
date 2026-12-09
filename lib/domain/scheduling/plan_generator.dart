import 'dart:math' as math;

import 'package:tendra/domain/models/availability.dart';
import 'package:tendra/domain/models/date_key.dart';

/// Tendra's study-plan engine (Feature Group 6).
///
/// Pure Dart: no Flutter or Firebase imports, so every rule is unit-tested.
/// It only PROPOSES sessions. Saving them is the repository's job, and only
/// after the student has reviewed the plan.
///
/// Rules it never breaks (CLAUDE.md §3, DEC-001):
/// - no session on or after its exam date (M4, M22),
/// - no session outside the student's study times (M15),
/// - no overlapping sessions, and nothing in the past,
/// - kept sessions (finished, partial, interrupted, in progress) are never
///   moved: their time is simply busy (M17),
/// - work that does not fit is reported, never silently dropped.

/// One topic that still needs study.
class PlanTopic {
  const PlanTopic({
    required this.topicId,
    required this.name,
    required this.remainingMinutes,
  });

  final String topicId;
  final String name;

  /// Estimated minutes minus credited study (M3). Completed topics are
  /// left out by the caller.
  final int remainingMinutes;
}

/// One exam with the topics to plan for it.
class PlanExam {
  const PlanExam({
    required this.examId,
    required this.title,
    required this.examDate,
    required this.topics,
  });

  final String examId;
  final String title;

  /// Calendar-day deadline: nothing is planned on or after this day.
  final DateTime examDate;
  final List<PlanTopic> topics;
}

/// Time that is already taken, e.g. a finished session.
class BusyTime {
  const BusyTime(this.start, this.end);

  final DateTime start;
  final DateTime end;
}

/// One session the engine proposes.
class PlannedSession {
  const PlannedSession({
    required this.examId,
    required this.topicId,
    required this.start,
    required this.minutes,
  });

  final String examId;
  final String topicId;

  /// Local start time.
  final DateTime start;
  final int minutes;

  DateTime get end => start.add(Duration(minutes: minutes));
}

/// Work that did not fit before its exam date.
class UnfitWork {
  const UnfitWork({
    required this.examId,
    required this.topicId,
    required this.minutes,
  });

  final String examId;
  final String topicId;
  final int minutes;
}

/// What the engine proposes: the sessions, plus anything that did not fit.
class PlanResult {
  const PlanResult({required this.sessions, required this.unfit});

  /// Earliest first.
  final List<PlannedSession> sessions;
  final List<UnfitWork> unfit;

  int get plannedMinutes => sessions.fold(0, (sum, s) => sum + s.minutes);
  int get unfitMinutes => unfit.fold(0, (sum, u) => sum + u.minutes);
  bool get fitsAll => unfit.isEmpty;
}

abstract final class PlanGenerator {
  /// Recommended session length (M18).
  static const recommendedMinutes = 30;

  /// Shortest session (M18).
  static const minMinutes = 15;

  /// At most this many sessions of the same topic on one day, so a topic is
  /// spread out instead of crammed (approved 8 Dec 2026).
  static const maxSameTopicPerDay = 2;

  /// Cuts a topic's remaining minutes into sessions:
  /// - 30-minute sessions (M18),
  /// - a last piece of 15 minutes or more becomes its own session,
  /// - a last piece under 15 minutes joins the session before it (up to 44),
  /// - a topic with less than 15 minutes left gets one 15-minute session.
  static List<int> splitIntoSessions(int minutes) {
    if (minutes <= 0) return const [];
    if (minutes < minMinutes) return const [minMinutes];
    final full = minutes ~/ recommendedMinutes;
    final rest = minutes % recommendedMinutes;
    if (rest == 0) return List.filled(full, recommendedMinutes);
    if (rest >= minMinutes) {
      return [...List.filled(full, recommendedMinutes), rest];
    }
    return [
      ...List.filled(full - 1, recommendedMinutes),
      recommendedMinutes + rest,
    ];
  }

  /// Proposes a plan.
  ///
  /// Exams are planned earliest exam date first (M10). Inside an exam the
  /// topics take turns, and each session goes into the earliest free study
  /// time before that exam's date. Exams on or before today are skipped.
  static PlanResult generate({
    required DateTime now,
    required List<PlanExam> exams,
    required WeeklyAvailability weekly,
    List<AvailabilityException> exceptions = const [],
    List<BusyTime> busy = const [],
  }) {
    final today = DateKey.dateOnly(now);
    final eligible =
        [
          for (final exam in exams)
            if (DateKey.dateOnly(exam.examDate).isAfter(today)) exam,
        ]..sort((a, b) {
          final byDate = a.examDate.compareTo(b.examDate);
          return byDate != 0 ? byDate : a.title.compareTo(b.title);
        });
    if (eligible.isEmpty) return const PlanResult(sessions: [], unfit: []);

    final days = _days(today, DateKey.dateOnly(eligible.last.examDate));
    final free = {
      for (final day in days)
        day: _freeTime(day, now, today, weekly, exceptions, busy),
    };

    final sessions = <PlannedSession>[];
    final unfit = <String, UnfitWork>{};
    final topicDayCount = <String, int>{};

    for (final exam in eligible) {
      final examDay = DateKey.dateOnly(exam.examDate);
      for (final piece in _takingTurns(exam.topics)) {
        PlannedSession? placed;
        for (final day in days) {
          if (!day.isBefore(examDay)) break; // never on or after the exam
          final countKey = '${DateKey.format(day)}|${piece.topicId}';
          if ((topicDayCount[countKey] ?? 0) >= maxSameTopicPerDay) continue;
          for (final gap in free[day]!) {
            if (gap.length < piece.minutes) continue;
            placed = PlannedSession(
              examId: exam.examId,
              topicId: piece.topicId,
              start: day.add(Duration(minutes: gap.start)),
              minutes: piece.minutes,
            );
            gap.start += piece.minutes;
            topicDayCount[countKey] = (topicDayCount[countKey] ?? 0) + 1;
            break;
          }
          if (placed != null) break;
        }
        if (placed != null) {
          sessions.add(placed);
        } else {
          final key = '${exam.examId}|${piece.topicId}';
          unfit[key] = UnfitWork(
            examId: exam.examId,
            topicId: piece.topicId,
            minutes: (unfit[key]?.minutes ?? 0) + piece.minutes,
          );
        }
      }
    }

    sessions.sort((a, b) => a.start.compareTo(b.start));
    return PlanResult(sessions: sessions, unfit: unfit.values.toList());
  }

  /// The free study time left on [day]: its study times (M15), minus time
  /// already passed today and minus [busy] time. Earliest first. Used by
  /// recovery (M19, M24) to offer other times. Empty for a day before today.
  static List<TimeWindow> freeWindows({
    required DateTime day,
    required DateTime now,
    required WeeklyAvailability weekly,
    List<AvailabilityException> exceptions = const [],
    List<BusyTime> busy = const [],
  }) {
    final date = DateKey.dateOnly(day);
    final today = DateKey.dateOnly(now);
    if (date.isBefore(today)) return const [];
    return [
      for (final gap in _freeTime(date, now, today, weekly, exceptions, busy))
        TimeWindow(gap.start, gap.end),
    ];
  }

  /// Every calendar day from [today] up to (not including) [lastExamDay].
  static List<DateTime> _days(DateTime today, DateTime lastExamDay) => [
    for (
      var day = today;
      day.isBefore(lastExamDay);
      day = DateTime(day.year, day.month, day.day + 1)
    )
      day,
  ];

  /// The day's study times, minus time already passed today and minus busy
  /// time. Minutes after midnight, earliest first.
  static List<_Gap> _freeTime(
    DateTime day,
    DateTime now,
    DateTime today,
    WeeklyAvailability weekly,
    List<AvailabilityException> exceptions,
    List<BusyTime> busy,
  ) {
    var gaps = [
      for (final window in windowsOnDate(day, weekly, exceptions))
        _Gap(window.start, window.end),
    ];

    if (day == today) {
      // Start at the next 5-minute mark after now.
      final nowMinutes = now.hour * 60 + now.minute + (now.second > 0 ? 1 : 0);
      final from = ((nowMinutes + 4) ~/ 5) * 5;
      gaps = [
        for (final gap in gaps)
          if (gap.end > from) _Gap(math.max(gap.start, from), gap.end),
      ];
    }

    for (final taken in busy) {
      final start = taken.start.difference(day).inMinutes;
      final end = taken.end.difference(day).inMinutes;
      if (end <= 0 || start >= 24 * 60) continue; // another day
      gaps = [for (final gap in gaps) ...gap.without(start, end)];
    }

    return [
      for (final gap in gaps)
        if (gap.length > 0) gap,
    ]..sort((a, b) => a.start.compareTo(b.start));
  }

  /// The topics' sessions in turns: each topic's first session, then each
  /// topic's second, and so on.
  static List<({String topicId, int minutes})> _takingTurns(
    List<PlanTopic> topics,
  ) {
    final pieces = [
      for (final topic in topics) splitIntoSessions(topic.remainingMinutes),
    ];
    final longest = pieces.fold(0, (max, list) => math.max(max, list.length));
    return [
      for (var round = 0; round < longest; round++)
        for (var t = 0; t < topics.length; t++)
          if (round < pieces[t].length)
            (topicId: topics[t].topicId, minutes: pieces[t][round]),
    ];
  }
}

/// Free minutes inside one day: [start, end).
class _Gap {
  _Gap(this.start, this.end);

  int start;
  final int end;

  int get length => end - start;

  /// This gap with [from, to) taken out: zero, one or two pieces.
  List<_Gap> without(int from, int to) {
    if (to <= start || from >= end) return [this];
    return [if (from > start) _Gap(start, from), if (to < end) _Gap(to, end)];
  }
}
