import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:tendra/data/repositories/auth_repository.dart';
import 'package:tendra/data/repositories/availability_repository.dart';
import 'package:tendra/data/repositories/session_repository.dart';
import 'package:tendra/domain/models/availability.dart';
import 'package:tendra/domain/models/date_key.dart';
import 'package:tendra/domain/models/study_session.dart';
import 'package:tendra/domain/models/topic.dart';
import 'package:tendra/ui/exams/view_models/exams_view_model.dart';
import 'package:tendra/ui/topics/view_models/topics_view_model.dart';
import 'package:tendra/utils/clock.dart';

/// The one thing Home recommends next, before a study plan exists.
///
/// The steps follow the Academic MVP workflow: exam, then topics, then
/// study times, then the plan.
enum HomeNextStep {
  addExam,
  addTopics,

  setStudyTimes,

  generatePlan,

  /// A plan with upcoming sessions exists. Today's focus replaces this in
  /// Feature Group 6b.
  planReady,
}

/// Everything the Home View needs to draw itself.
///
/// UI state is immutable: the ViewModel creates a new [HomeUiState] whenever
/// something changes, and the View rebuilds.
///
/// Every number here comes from real data. Study sessions do not exist yet
/// (Feature Group 7), so studied minutes and leaves are 0 until they do.
/// They are never estimated or invented.
class HomeUiState {
  const HomeUiState({
    required this.greeting,
    required this.dateLabel,
    required this.today,
    this.firstName,
    this.nextExam,
    this.nextExamTopics = const [],
    this.isLoadingExams = false,
    this.isLoadingTopics = false,
    this.weekly,
    this.upcomingSessions = const [],
    this.examTitles = const {},
    this.studiedMinutes = 0,
    this.leaves = 0,
    this.leavesToday = 0,
  });

  /// Planned sessions that have not ended yet, earliest first.
  final List<StudySession> upcomingSessions;

  /// Exam id → title, for naming a session's exam.
  final Map<String, String> examTitles;

  bool get hasPlan => upcomingSessions.isNotEmpty;

  /// The next planned session, or null when there is no plan.
  StudySession? get nextSession => upcomingSessions.firstOrNull;

  /// The student's usual week, or null while it loads.
  final WeeklyAvailability? weekly;

  /// True once at least one day has a study time.
  bool get hasStudyTimes => weekly?.hasAnyTime ?? false;

  /// Calculated study minutes in a usual week (M15).
  int get weeklyStudyMinutes => weekly?.weeklyMinutes ?? 0;

  /// Days of the week with at least one study time.
  int get studyDays => weekly?.studyDays ?? 0;

  /// "Good morning" / "Good afternoon" / "Good evening".
  final String greeting;

  /// Upper-case date shown above the greeting, e.g. "TUESDAY, NOVEMBER 24".
  final String dateLabel;

  /// Today's date (time removed).
  final DateTime today;

  /// Student's first name for "Good morning, Maya." (null if unknown).
  final String? firstName;

  /// The soonest upcoming active exam, or null when there is none.
  final ExamListItem? nextExam;

  /// The next exam's topics (empty when there is no next exam).
  final List<Topic> nextExamTopics;

  final bool isLoadingExams;
  final bool isLoadingTopics;

  /// Confirmed focused minutes for the next exam. 0 until sessions exist.
  final int studiedMinutes;

  /// Leaves earned for the next exam (one per 30 confirmed focused
  /// minutes), and how many of them today. 0 until sessions exist.
  final int leaves;
  final int leavesToday;

  /// "Good morning, " — the part of the greeting before the name.
  String get greetingStart => firstName == null ? '$greeting.' : '$greeting, ';

  /// "Maya." or null when the name is unknown.
  String? get greetingName => firstName == null ? null : '$firstName.';

  /// "Good morning, Maya." or "Good morning."
  String get greetingLine => greetingStart + (greetingName ?? '');

  /// Total estimated minutes of the next exam's topics.
  int get estimatedMinutes =>
      nextExamTopics.fold(0, (sum, topic) => sum + topic.estimatedMinutes);

  /// Planned study time done, 0–100, or null when nothing is estimated yet.
  /// This is progress through the plan, NOT a mastery score.
  int? get preparedPercent {
    if (estimatedMinutes <= 0) return null;
    final ratio = (studiedMinutes / estimatedMinutes).clamp(0.0, 1.0);
    return (ratio * 100).floor();
  }

  /// What Home suggests next. There is no plan yet, so this is always set.
  HomeNextStep get nextStep {
    if (hasPlan) return HomeNextStep.planReady;
    if (nextExam == null) return HomeNextStep.addExam;
    if (nextExamTopics.isEmpty) return HomeNextStep.addTopics;
    if (!hasStudyTimes) return HomeNextStep.setStudyTimes;
    return HomeNextStep.generatePlan;
  }

  /// Monday to Sunday of the current week.
  List<DateTime> get week {
    final monday = today.subtract(Duration(days: today.weekday - 1));
    return [
      for (var i = 0; i < 7; i++)
        DateTime(monday.year, monday.month, monday.day + i),
    ];
  }
}

/// ViewModel for the Home tab (MVVM).
///
/// Greeting, date, the student's name, the next exam with its topics, and
/// the next setup step. Today's focus and the week's sessions are added once
/// study plans and sessions exist.
class HomeViewModel extends Notifier<HomeUiState> {
  @override
  HomeUiState build() {
    final now = ref.watch(clockProvider)();
    final user = ref.watch(currentUserProvider).value;
    final exams = ref.watch(examsViewModelProvider);
    final weekly = ref.watch(weeklyAvailabilityProvider);
    final sessions = ref.watch(sessionsProvider).value ?? const [];
    final nextExam = exams.value
        ?.where((item) => item.daysLeft >= 0)
        .firstOrNull;

    final topics = nextExam == null
        ? null
        : ref.watch(topicsViewModelProvider(nextExam.exam.id));

    return HomeUiState(
      greeting: greetingFor(now),
      dateLabel: DateFormat('EEEE, MMMM d').format(now).toUpperCase(),
      today: DateKey.dateOnly(now),
      firstName: user?.firstName,
      nextExam: nextExam,
      nextExamTopics: topics?.value ?? const [],
      isLoadingExams: exams.isLoading && !exams.hasValue,
      isLoadingTopics: topics != null && topics.isLoading && !topics.hasValue,
      weekly: weekly.value,
      upcomingSessions: [
        for (final session in sessions)
          if (session.isUpcoming(now)) session,
      ],
      examTitles: {
        for (final item in exams.value ?? const <ExamListItem>[])
          item.exam.id: item.exam.title,
      },
    );
  }

  /// Picks the greeting from the local hour.
  static String greetingFor(DateTime time) {
    if (time.hour < 12) return 'Good morning';
    if (time.hour < 18) return 'Good afternoon';
    return 'Good evening';
  }
}

final homeViewModelProvider =
    NotifierProvider.autoDispose<HomeViewModel, HomeUiState>(HomeViewModel.new);

/// Study time in words: "45 min", "2 h" or "4 h 30 min".
String formatStudyTime(int minutes) {
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  if (hours == 0) return '$rest min';
  if (rest == 0) return '$hours h';
  return '$hours h $rest min';
}
