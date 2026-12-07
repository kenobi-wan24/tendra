import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:tendra/data/repositories/auth_repository.dart';
import 'package:tendra/ui/exams/view_models/exams_view_model.dart';
import 'package:tendra/utils/clock.dart';

/// Everything the Home View needs to draw itself.
///
/// UI state is immutable: the ViewModel creates a new [HomeUiState] whenever
/// something changes, and the View rebuilds.
class HomeUiState {
  const HomeUiState({
    required this.greeting,
    required this.dateLabel,
    this.firstName,
    this.nextExam,
    this.isLoadingExams = false,
  });

  /// "Good morning" / "Good afternoon" / "Good evening".
  final String greeting;

  /// Upper-case date shown above the greeting, e.g. "TUESDAY, NOVEMBER 24".
  final String dateLabel;

  /// Student's first name for "Good morning, Maya." (null if unknown).
  final String? firstName;

  /// The soonest upcoming active exam, or null when there is none.
  final ExamListItem? nextExam;

  final bool isLoadingExams;

  /// "Good morning, Maya." or "Good morning."
  String get greetingLine =>
      firstName == null ? '$greeting.' : '$greeting, $firstName.';
}

/// ViewModel for the Home tab (MVVM).
///
/// Greeting, date, the student's name and the next exam. Today's focus and
/// the weekly rhythm are added once study sessions exist.
class HomeViewModel extends Notifier<HomeUiState> {
  @override
  HomeUiState build() {
    final now = ref.watch(clockProvider)();
    final user = ref.watch(currentUserProvider).value;
    final exams = ref.watch(examsViewModelProvider);

    return HomeUiState(
      greeting: greetingFor(now),
      dateLabel: DateFormat('EEEE, MMMM d').format(now).toUpperCase(),
      firstName: user?.firstName,
      nextExam: exams.value?.where((item) => item.daysLeft >= 0).firstOrNull,
      isLoadingExams: exams.isLoading && !exams.hasValue,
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
