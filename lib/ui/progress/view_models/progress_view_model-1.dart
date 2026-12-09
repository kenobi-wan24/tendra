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

/// One topic on the Progress tab.
class TopicProgress {
  const TopicProgress({required this.topic, required this.studiedMinutes});

  final Topic topic;

  /// Credited focused minutes (M3). Never planned minutes.
  final int studiedMinutes;

  int get leftMinutes =>
      StudyProgress.remainingMinutes(topic.estimatedMinutes, studiedMinutes);

  /// Only the student marks a topic complete. Studied minutes never do.
  bool get isComplete => topic.completionConfirmed;
}

/// One exam's preparation and leaves (PRG-01).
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

  int get estimatedMinutes =>
      topics.fold(0, (sum, t) => sum + t.topic.estimatedMinutes);

  int get leftMinutes =>
      StudyProgress.remainingMinutes(estimatedMinutes, studiedMinutes);

  /// "X% prepared" (H9). Null when no topic has an estimate yet.
  int? get preparedPercent =>
      StudyProgress.preparedPercent(studiedMinutes, estimatedMinutes);

  int get completeTopics => topics.where((t) => t.isComplete).length;
}

/// Sessions of one day in the study history (PRG-04), latest first.
class HistoryDay {
  const HistoryDay({required this.day, required this.items});

  final DateTime day;
  final List<ScheduleItem> items;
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

  /// Sessions that happened or are waiting for confirmation, newest day
  /// first. Upcoming sessions and sessions replaced by a newer plan are
  /// left out (owner decision, 9 Dec 2026).
  final List<HistoryDay> history;

  DateTime get today => DateKey.dateOnly(now);

  int get weekMinutes => minutesByDay.fold(0, (sum, m) => sum + m);

  /// Sessions this week that credited study time (counted on the same
  /// day as their minutes).
  final int weekSessions;

  int get totalLeaves => exams.fold(0, (sum, e) => sum + e.leaves);

  /// Every topic of the shown exams, for the confidence section.
  List<TopicProgress> get allTopics => [
    for (final exam in exams) ...exam.topics,
  ];

  bool get hasHistory => history.isNotEmpty;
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
            TopicProgress(
              topic: topic,
              studiedMinutes: credited[topic.id] ?? 0,
            ),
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

  final days = <DateTime, List<ScheduleItem>>{};
  for (final item in schedule.items) {
    if (!belongsInHistory(item, now)) continue;
    days.putIfAbsent(item.day, () => []).add(item);
  }
  final history = [
    for (final day in days.keys.toList()..sort((a, b) => b.compareTo(a)))
      HistoryDay(
        day: day,
        items: days[day]!
          ..sort(
            (a, b) => b.session.plannedStart.compareTo(a.session.plannedStart),
          ),
      ),
  ];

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
