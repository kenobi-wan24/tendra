import 'package:tendra/domain/models/date_key.dart';
import 'package:tendra/domain/models/study_session.dart';

/// Credited study time and leaves (M3, M13, D4). Pure Dart.
///
/// - Only completed and partly done sessions credit minutes, and only their
///   actual focused minutes, never planned minutes.
/// - One leaf for every 30 credited minutes of an exam. Leftover minutes
///   carry over to the next leaf; partly grown leaves are never shown
///   (leaf remainder rule approved 8 Dec 2026; D4).
abstract final class StudyProgress {
  static const minutesPerLeaf = 30;

  /// Credited minutes for each topic id.
  static Map<String, int> creditedByTopic(Iterable<StudySession> sessions) {
    final totals = <String, int>{};
    for (final session in sessions) {
      final minutes = session.creditedMinutes;
      if (minutes <= 0) continue;
      totals[session.topicId] = (totals[session.topicId] ?? 0) + minutes;
    }
    return totals;
  }

  /// Credited minutes for one exam.
  static int creditedForExam(Iterable<StudySession> sessions, String examId) =>
      sessions
          .where((s) => s.examId == examId)
          .fold(0, (sum, s) => sum + s.creditedMinutes);

  /// Leaves for [creditedMinutes].
  static int leavesFor(int creditedMinutes) =>
      creditedMinutes ~/ minutesPerLeaf;

  /// Leaves for an exam, and how many of them grew today (sessions that
  /// ended today).
  static ({int total, int today}) leavesForExam(
    Iterable<StudySession> sessions,
    String examId,
    DateTime now,
  ) {
    final today = DateKey.dateOnly(now);
    var all = 0;
    var beforeToday = 0;
    for (final session in sessions.where((s) => s.examId == examId)) {
      final minutes = session.creditedMinutes;
      all += minutes;
      final ended = session.endedAt;
      if (ended == null || DateKey.dateOnly(ended).isBefore(today)) {
        beforeToday += minutes;
      }
    }
    final total = leavesFor(all);
    return (total: total, today: total - leavesFor(beforeToday));
  }

  /// What is still to study: the estimate minus credited minutes, never
  /// below zero (M3).
  static int remainingMinutes(int estimatedMinutes, int creditedMinutes) {
    final left = estimatedMinutes - creditedMinutes;
    return left < 0 ? 0 : left;
  }
}
