import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tendra/data/repositories/availability_repository.dart';
import 'package:tendra/data/repositories/session_repository.dart';
import 'package:tendra/domain/models/availability.dart';
import 'package:tendra/domain/models/date_key.dart';
import 'package:tendra/domain/models/study_session.dart';
import 'package:tendra/ui/core/ui/load_segment.dart';
import 'package:tendra/ui/core/ui/tendra_status_mark.dart';
import 'package:tendra/ui/exams/view_models/exams_view_model.dart';
import 'package:tendra/ui/topics/view_models/topics_view_model.dart';
import 'package:tendra/utils/clock.dart';

/// One session, ready to draw: names joined in, status worked out.
class ScheduleItem {
  const ScheduleItem({
    required this.session,
    required this.topicName,
    required this.examTitle,
    required this.status,
    required this.statusText,
    required this.canStart,
  });

  /// The session's timer was started and not finished: it can be reopened.
  bool get canContinue => session.status == SessionStatus.inProgress;

  /// The app closed mid-session: the student confirms what happened (O-1).
  bool get needsInterruptionConfirm =>
      session.status == SessionStatus.interrupted;

  final StudySession session;
  final String topicName;
  final String examTitle;

  /// The mark to draw. Status is always a mark plus [statusText].
  final TendraStatus status;
  final String statusText;

  /// A planned session from today that has not ended yet (approved 8 Dec
  /// 2026: today's sessions may start early; future days may not).
  final bool canStart;

  DateTime get day => DateKey.dateOnly(session.plannedStart);
}

/// Everything Home and the Plan tab need about the schedule.
class ScheduleData {
  const ScheduleData({
    required this.now,
    required this.items,
    required this.weekly,
    required this.exceptions,
    this.isLoading = false,
  });

  final DateTime now;

  /// Every session except superseded ones, earliest first.
  final List<ScheduleItem> items;

  final WeeklyAvailability weekly;
  final List<AvailabilityException> exceptions;
  final bool isLoading;

  DateTime get today => DateKey.dateOnly(now);

  /// Sessions on [day], earliest first.
  List<ScheduleItem> on(DateTime day) {
    final date = DateKey.dateOnly(day);
    return [
      for (final item in items)
        if (item.day == date) item,
    ];
  }

  /// Planned sessions whose time passed without the timer, earliest
  /// first: they need the student's confirmation (M16, H10).
  List<ScheduleItem> get needingConfirmation => [
    for (final item in items)
      if (item.session.needsConfirmation(now)) item,
  ];

  /// Today's focus: a session already running comes first, then the next
  /// planned session that has not ended yet.
  ScheduleItem? get upNext {
    for (final item in items) {
      if (item.canContinue) return item;
    }
    for (final item in items) {
      if (item.session.isUpcoming(now)) return item;
    }
    return null;
  }

  /// True once a plan with sessions still to come exists.
  bool get hasUpcoming => upNext != null;

  /// True once any plan was saved (even if every session has passed).
  bool get hasAnySessions => items.isNotEmpty;

  /// The student's available minutes on [day] (M15, after date changes).
  int availableMinutesOn(DateTime day) => windowsOnDate(
    day,
    weekly,
    exceptions,
  ).fold(0, (sum, window) => sum + window.minutes);

  /// Monday to Sunday of the week that contains [day].
  static List<DateTime> weekOf(DateTime day) {
    final date = DateKey.dateOnly(day);
    final monday = date.subtract(Duration(days: date.weekday - 1));
    return [
      for (var i = 0; i < 7; i++)
        DateTime(monday.year, monday.month, monday.day + i),
    ];
  }
}

/// The display state for a stored status (M20). "Needs confirmation" is
/// worked out here and never stored.
///
/// Open item (CLAUDE.md §5): `missed` has no mark of its own in the Figma
/// status set. Until one is designed it uses the planned ring with the
/// word "Missed", so the words carry the meaning.
({TendraStatus status, String text}) displayStatus(
  StudySession session,
  DateTime now,
) {
  return switch (session.status) {
    SessionStatus.planned when session.needsConfirmation(now) => (
      status: TendraStatus.needsConfirmation,
      text: 'Time passed. Confirm what happened.',
    ),
    // O-2: a session made by an accepted recovery says it was moved.
    SessionStatus.planned when session.isRecovered => (
      status: TendraStatus.moved,
      text: 'Moved to a new time',
    ),
    SessionStatus.planned => (status: TendraStatus.planned, text: 'Planned'),
    SessionStatus.inProgress => (
      status: TendraStatus.planned,
      text: 'In progress',
    ),
    SessionStatus.completed => (status: TendraStatus.done, text: 'Done'),
    SessionStatus.partial => (
      status: TendraStatus.partlyDone,
      text: 'Partly done',
    ),
    SessionStatus.interrupted => (
      status: TendraStatus.interrupted,
      text: 'Interrupted. Confirm what happened.',
    ),
    SessionStatus.missed => (status: TendraStatus.missed, text: 'Missed'),
    SessionStatus.superseded => (
      status: TendraStatus.planned,
      text: 'Replaced by a newer plan',
    ),
  };
}

/// The block colour for a session inside a week track.
LoadState loadStateFor(TendraStatus status) => switch (status) {
  TendraStatus.done => LoadState.done,
  TendraStatus.partlyDone => LoadState.partlyDone,
  TendraStatus.moved => LoadState.moved,
  TendraStatus.needsConfirmation ||
  TendraStatus.interrupted => LoadState.needsConfirmation,
  TendraStatus.planned => LoadState.planned,
  TendraStatus.missed => LoadState.missed,
};

/// The schedule, live: sessions joined with exam titles and topic names.
/// Read by Home (Today's focus, the week strip) and the Plan tab.
final scheduleProvider = Provider.autoDispose<ScheduleData>((ref) {
  final now = ref.watch(clockProvider)();
  final sessionsAsync = ref.watch(sessionsProvider);
  final exams = ref.watch(examsViewModelProvider).value ?? const [];
  final weekly = ref.watch(weeklyAvailabilityProvider).value;
  final exceptions = ref.watch(availabilityExceptionsProvider).value;

  final sessions = [
    for (final session in sessionsAsync.value ?? const <StudySession>[])
      if (session.status != SessionStatus.superseded) session,
  ];

  final examTitles = {for (final item in exams) item.exam.id: item.exam.title};
  final topicNames = <String, String>{};
  for (final examId in {for (final s in sessions) s.examId}) {
    final topics = ref.watch(topicsViewModelProvider(examId)).value;
    for (final topic in topics ?? const []) {
      topicNames[topic.id] = topic.name;
    }
  }

  final today = DateKey.dateOnly(now);
  return ScheduleData(
    now: now,
    isLoading: sessionsAsync.isLoading && !sessionsAsync.hasValue,
    weekly: weekly ?? WeeklyAvailability.empty,
    exceptions: exceptions ?? const [],
    items: [
      for (final session in sessions)
        () {
          final shown = displayStatus(session, now);
          return ScheduleItem(
            session: session,
            topicName: topicNames[session.topicId] ?? 'Topic',
            examTitle: examTitles[session.examId] ?? 'Exam',
            status: shown.status,
            statusText: shown.text,
            canStart:
                session.isUpcoming(now) &&
                DateKey.dateOnly(session.plannedStart) == today,
          );
        }(),
    ],
  );
});

/// What the Plan tab shows: the selected day, and day or week view. Kept
/// outside the screen so Home's week strip can open a day on the Plan tab.
class ScheduleSelection {
  const ScheduleSelection({this.day, this.showWeek = false});

  /// Null means today.
  final DateTime? day;
  final bool showWeek;
}

class ScheduleSelectionNotifier extends Notifier<ScheduleSelection> {
  @override
  ScheduleSelection build() => const ScheduleSelection();

  /// Opens [day] in the day view.
  void selectDay(DateTime day) =>
      state = ScheduleSelection(day: DateKey.dateOnly(day));

  /// Moves to [day] (previous, next or this week) and keeps the current
  /// view: the week view stays the week view.
  void moveTo(DateTime day) => state = ScheduleSelection(
    day: DateKey.dateOnly(day),
    showWeek: state.showWeek,
  );

  void showWeek(bool week) =>
      state = ScheduleSelection(day: state.day, showWeek: week);
}

final scheduleSelectionProvider =
    NotifierProvider<ScheduleSelectionNotifier, ScheduleSelection>(
      ScheduleSelectionNotifier.new,
    );
