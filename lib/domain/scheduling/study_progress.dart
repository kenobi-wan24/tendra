import 'package:tendra/domain/models/date_key.dart';
import 'package:tendra/domain/models/study_session.dart';

/// Credited study time and leaves (M3, M13, M23). Pure Dart.
///
/// Two separate measures, never mixed:
/// - **Focused minutes**: only completed and partly done sessions credit
///   minutes, and only their confirmed actual focused minutes, never
///   planned minutes. Preparation progress uses these (M13).
/// - **Leaves** (M23, approved 9 Dec 2026, replaces the 30-minute rule):
///   one completed session with at least [minutesForLeaf] confirmed
///   focused minutes grows exactly one leaf. Partly done, missed, moved
///   (superseded), interrupted and still-to-confirm sessions grow none.
///   Leaves are never used for progress or readiness.
abstract final class StudyProgress {
  /// The fewest confirmed focused minutes a completed session needs to
  /// grow a leaf (the shortest session Tendra plans, M18).
  static const minutesForLeaf = 15;

  /// Credited minutes for each topic id.
  static Map<String, int> creditedByTopic(Iterable<StudySession> sessions) {
    final totals = <String, int>{};
    for (final session in _distinct(sessions)) {
      final minutes = session.creditedMinutes;
      if (minutes <= 0) continue;
      totals[session.topicId] = (totals[session.topicId] ?? 0) + minutes;
    }
    return totals;
  }

  /// Credited minutes for one exam.
  static int creditedForExam(Iterable<StudySession> sessions, String examId) =>
      _distinct(sessions)
          .where((s) => s.examId == examId)
          .fold(0, (total, s) => total + s.creditedMinutes);

  /// Whether [session] grows a leaf: completed, with at least
  /// [minutesForLeaf] confirmed focused minutes. At most one leaf, however
  /// long it was planned or studied.
  static bool growsLeaf(StudySession session) =>
      session.status == SessionStatus.completed &&
      (session.focusedMinutes ?? 0) >= minutesForLeaf;

  /// Leaves for an exam, and how many of them grew today (the session was
  /// finished or confirmed today).
  static ({int total, int today}) leavesForExam(
    Iterable<StudySession> sessions,
    String examId,
    DateTime now,
  ) {
    final today = DateKey.dateOnly(now);
    var total = 0;
    var grewToday = 0;
    for (final session in _distinct(sessions)) {
      if (session.examId != examId || !growsLeaf(session)) continue;
      total++;
      final earned = session.endedAt ?? session.confirmedAt;
      if (earned != null && DateKey.dateOnly(earned) == today) grewToday++;
    }
    return (total: total, today: grewToday);
  }

  /// Leaves for one topic, and how many grew today (same rule as
  /// [leavesForExam]).
  static ({int total, int today}) leavesForTopic(
    Iterable<StudySession> sessions,
    String topicId,
    DateTime now,
  ) {
    final today = DateKey.dateOnly(now);
    var total = 0;
    var grewToday = 0;
    for (final session in _distinct(sessions)) {
      if (session.topicId != topicId || !growsLeaf(session)) continue;
      total++;
      if (DateKey.dateOnly(_leafDay(session)) == today) grewToday++;
    }
    return (total: total, today: grewToday);
  }

  /// Leaves that grew from [from] to [to] (calendar days, both included).
  static int leavesBetween(
    Iterable<StudySession> sessions,
    DateTime from,
    DateTime to,
  ) {
    final first = DateKey.dateOnly(from);
    final last = DateKey.dateOnly(to);
    return _distinct(sessions).where((session) {
      if (!growsLeaf(session)) return false;
      final day = DateKey.dateOnly(_leafDay(session));
      return !day.isBefore(first) && !day.isAfter(last);
    }).length;
  }

  /// The day a leaf grew: when the session was finished or confirmed,
  /// else its planned day.
  static DateTime _leafDay(StudySession session) =>
      session.endedAt ?? session.confirmedAt ?? session.plannedStart;

  /// One entry per session id (the last one wins), so a session counted
  /// twice, for example after a retry or a sync, never counts twice.
  static Iterable<StudySession> _distinct(Iterable<StudySession> sessions) =>
      {for (final session in sessions) session.id: session}.values;

  /// What is still to study: the estimate minus credited minutes, never
  /// below zero (M3).
  static int remainingMinutes(int estimatedMinutes, int creditedMinutes) {
    final left = estimatedMinutes - creditedMinutes;
    return left < 0 ? 0 : left;
  }

  /// "X% prepared" (H9, approved 9 Dec 2026): credited focused minutes
  /// divided by estimated minutes, rounded down and never above 100. Null
  /// when nothing is estimated. It is progress through the planned study
  /// time, NOT a mastery score.
  static int? preparedPercent(int creditedMinutes, int estimatedMinutes) {
    if (estimatedMinutes <= 0) return null;
    final ratio = (creditedMinutes / estimatedMinutes).clamp(0.0, 1.0);
    return (ratio * 100).floor();
  }

  /// Credited minutes for each calendar day, keyed by the date (time
  /// removed). A session counts on the day it was started, or on its
  /// planned day when it was confirmed without the timer.
  static Map<DateTime, int> creditedByDay(Iterable<StudySession> sessions) {
    final totals = <DateTime, int>{};
    for (final session in _distinct(sessions)) {
      final minutes = session.creditedMinutes;
      if (minutes <= 0) continue;
      final day = DateKey.dateOnly(session.startedAt ?? session.plannedStart);
      totals[day] = (totals[day] ?? 0) + minutes;
    }
    return totals;
  }
}
