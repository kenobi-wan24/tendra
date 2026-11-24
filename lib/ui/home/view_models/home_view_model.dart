import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:tendra/utils/clock.dart';

/// Everything the Home View needs to draw itself.
///
/// UI state is immutable: the ViewModel creates a new [HomeUiState] whenever
/// something changes, and the View rebuilds.
class HomeUiState {
  const HomeUiState({required this.greeting, required this.dateLabel});

  /// "Good morning" / "Good afternoon" / "Good evening".
  final String greeting;

  /// Upper-case date shown above the greeting, e.g. "TUESDAY, NOVEMBER 24".
  final String dateLabel;
}

/// ViewModel for the Home tab (MVVM).
///
/// Foundation version: greeting and date only. From Day 3 it will read exams
/// and sessions from repositories to build "Today's focus" and "Next exam".
class HomeViewModel extends Notifier<HomeUiState> {
  @override
  HomeUiState build() {
    final now = ref.watch(clockProvider)();
    return HomeUiState(
      greeting: greetingFor(now),
      dateLabel: DateFormat('EEEE, MMMM d').format(now).toUpperCase(),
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
    NotifierProvider<HomeViewModel, HomeUiState>(HomeViewModel.new);
