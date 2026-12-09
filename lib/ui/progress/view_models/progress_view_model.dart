import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tendra/data/repositories/session_repository.dart';
import 'package:tendra/domain/models/date_key.dart';
import 'package:tendra/domain/models/study_session.dart';
import 'package:tendra/domain/models/topic.dart';
import 'package:tendra/domain/scheduling/study_progress.dart';
import 'package:tendra/ui/exams/view_models/exams_view_model.dart';
import 'package:tendra/ui/plan/view_models/schedule_view_model.dart';
import 'package:tendra/ui/topics/view_models/topics_view_model.dart';
import 'package:tendra/utils/clock.dart';

/// One topic on the Progress tab: one branch of the exam's tree.
class TopicProgress {
  const TopicProgress({
    required this.topic,
    required this.studiedMinutes,
    this.leaves = 0,
    this.leavesToday = 0,
    this.plannedSessions = 0,
  });

  final Topic topic;

  /// Credited focused minutes (M3). Never planned minutes.
  final int studiedMinutes;

  /// One per completed session of 15+ confirmed minutes (M23).
  final int leaves;
  final int leavesToday;

  /// Sessions still to come for this topic.
  final int plannedSessions;

  int get leftMinutes =>
      StudyProgress.remainingMinutes(topic.estimatedMinutes, studiedMinutes);

  /// "X% prepared" for the topic (H9). Null without an estimate.
  int? get preparedPercent =>
      StudyProgress.preparedPercent(studiedMinutes, topic.estimatedMinutes);

  /// Studied / estimated, 0 to 1: how much of the branch is solid.
  double get fraction => (preparedPercent ?? 0) / 100;

  /// Only the student marks a topic complete. Studied minutes never do.
  bool get isComplete => topic.completionConfirmed;
}

/// One exam's preparation (PRG-01).
class ExamProgress {
  const ExamProgress({
    required this.item,
    required this.topics,
    required this.studiedMinutes,
    required this.leaves,
    required this.leavesToday,
  });

  final ExamListItem item;
  final List<TopicProgress> topics;

  /// Credited focused minutes for the whole exam.
  final int studiedMinutes;

  /// One per completed session of 15+ confirmed minutes (M23). Never part
  /// of [preparedPercent].
  final int leaves;
  final int leavesToday;

  String get id => item.exam.id;

  int get estimatedMinutes =>
      topics.fold(0, (sum, t) => sum + t.topic.estimatedMinutes);

  /// "X% prepared" (H9). Null when no topic has an estimate yet.
  int? get preparedPercent =>
      StudyProgress.preparedPercent(studiedMinutes, estimatedMinutes);
}

/// Everything the Progress tab draws. Every number comes from stored
/// sessions and topics; nothing is estimated or invented.
class ProgressData {
  const ProgressData({
    required this.now,
    required this.exams,
    required this.week,
    required this.minutesByDay,
    required this.history,
    this.weekSessions = 0,
    this.weekLeaves = 0,
    this.isLoading = false,
  });

  final DateTime now;
  final bool isLoading;

  /// Active exams that have not passed, soonest first.
  final List<ExamProgress> exams;

  /// Monday to Sunday of this week.
  final List<DateTime> week;

  /// Credited minutes for each of [week]'s days.
  final List<int> minutesByDay;

  /// Sessions that happened or are waiting for confirmation, newest
  /// first. Upcoming sessions and sessions replaced by a newer plan are
  /// left out (owner decision, 9 Dec 2026).
  final List<ScheduleItem> history;

  /// Sessions this week that credited study time.
  final int weekSessions;

  /// Leaves grown this week.
  final int weekLeaves;

  DateTime get today => DateKey.dateOnly(now);

  int get weekMinutes => minutesByDay.fold(0, (sum, m) => sum + m);

  /// The exam to show: the chosen one, else the soonest.
  ExamProgress? examFor(String? chosenId) {
    for (final exam in exams) {
      if (exam.id == chosenId) return exam;
    }
    return exams.isEmpty ? null : exams.first;
  }
}

/// Whether a schedule item belongs in the study history.
bool belongsInHistory(ScheduleItem item, DateTime now) {
  final session = item.session;
  return switch (session.status) {
    // Still to come, or happening now: not history yet.
    SessionStatus.planned => session.needsConfirmation(now),
    SessionStatus.inProgress => false,
    // Replaced by a newer plan: never studied, left out.
    SessionStatus.superseded => false,
    SessionStatus.completed ||
    SessionStatus.partial ||
    SessionStatus.interrupted ||
    SessionStatus.missed => true,
  };
}

/// The Progress tab's data, live (MVVM: the View only draws this).
final progressProvider = Provider.autoDispose<ProgressData>((ref) {
  final now = ref.watch(clockProvider)();
  final examsAsync = ref.watch(examsViewModelProvider);
  final sessionsAsync = ref.watch(sessionsProvider);
  final schedule = ref.watch(scheduleProvider);
  final sessions = sessionsAsync.value ?? const <StudySession>[];

  final credited = StudyProgress.creditedByTopic(sessions);
  final planned = <String, int>{};
  for (final s in sessions) {
    if (s.isUpcoming(now)) planned[s.topicId] = (planned[s.topicId] ?? 0) + 1;
  }

  final exams = <ExamProgress>[];
  var topicsLoading = false;
  for (final item in examsAsync.value ?? const <ExamListItem>[]) {
    if (item.daysLeft < 0) continue;
    final topicsAsync = ref.watch(topicsViewModelProvider(item.exam.id));
    if (topicsAsync.isLoading && !topicsAsync.hasValue) topicsLoading = true;
    final leaves = StudyProgress.leavesForExam(sessions, item.exam.id, now);
    exams.add(
      ExamProgress(
        item: item,
        topics: [
          for (final topic in topicsAsync.value ?? const <Topic>[])
            () {
              final topicLeaves = StudyProgress.leavesForTopic(
                sessions,
                topic.id,
                now,
              );
              return TopicProgress(
                topic: topic,
                studiedMinutes: credited[topic.id] ?? 0,
                leaves: topicLeaves.total,
                leavesToday: topicLeaves.today,
                plannedSessions: planned[topic.id] ?? 0,
              );
            }(),
        ],
        studiedMinutes: StudyProgress.creditedForExam(sessions, item.exam.id),
        leaves: leaves.total,
        leavesToday: leaves.today,
      ),
    );
  }

  final today = DateKey.dateOnly(now);
  final monday = today.subtract(Duration(days: today.weekday - 1));
  final week = [
    for (var i = 0; i < 7; i++)
      DateTime(monday.year, monday.month, monday.day + i),
  ];
  final byDay = StudyProgress.creditedByDay(sessions);
  final weekSessions = {
    for (final s in sessions)
      if (s.creditedMinutes > 0 &&
          week.contains(DateKey.dateOnly(s.startedAt ?? s.plannedStart)))
        s.id,
  }.length;

  final history = [
    for (final item in schedule.items)
      if (belongsInHistory(item, now)) item,
  ]..sort((a, b) => b.session.plannedStart.compareTo(a.session.plannedStart));

  return ProgressData(
    now: now,
    isLoading:
        (examsAsync.isLoading && !examsAsync.hasValue) ||
        (sessionsAsync.isLoading && !sessionsAsync.hasValue) ||
        topicsLoading,
    exams: exams,
    week: week,
    minutesByDay: [for (final day in week) byDay[day] ?? 0],
    history: history,
    weekSessions: weekSessions,
    weekLeaves: StudyProgress.leavesBetween(sessions, week.first, week.last),
  );
});

/// Overview or History (PRG-01 / PRG-04). Kept outside the screen so the
/// chosen tab survives switching bottom-nav tabs.
class ProgressTabNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void showHistory(bool value) => state = value;
}

final progressShowHistoryProvider = NotifierProvider<ProgressTabNotifier, bool>(
  ProgressTabNotifier.new,
);

/// The exam chosen on Overview (null: the soonest one).
class ProgressExamNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void choose(String examId) => state = examId;
}

final progressExamProvider = NotifierProvider<ProgressExamNotifier, String?>(
  ProgressExamNotifier.new,
);
