import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:tendra/data/repositories/availability_repository.dart';
import 'package:tendra/data/repositories/firestore_write.dart';
import 'package:tendra/domain/models/availability.dart';
import 'package:tendra/domain/models/date_key.dart';
import 'package:tendra/utils/clock.dart';

/// The Study times screen's state: a DRAFT the student edits, plus what is
/// currently saved. Nothing reaches Firestore until "Save study times".
class AvailabilityDraft {
  const AvailabilityDraft({
    required this.weekly,
    required this.exceptions,
    required this.savedWeekly,
    required this.savedExceptions,
    required this.today,
    this.isSaving = false,
    this.errorMessage,
  });

  /// The week as the student is editing it.
  final WeeklyAvailability weekly;

  /// Date changes as the student is editing them, earliest first.
  final List<AvailabilityException> exceptions;

  /// What is saved now (to spot unsaved changes and removed dates).
  final WeeklyAvailability savedWeekly;
  final List<AvailabilityException> savedExceptions;

  final DateTime today;
  final bool isSaving;

  /// Why the last save failed, shown above the button.
  final String? errorMessage;

  /// Date changes from today on. Past ones stay stored as history but are
  /// not shown or edited.
  List<AvailabilityException> get upcomingExceptions => [
    for (final exception in exceptions)
      if (!exception.date.isBefore(today)) exception,
  ];

  bool get hasChanges =>
      weekly != savedWeekly || !_sameExceptions(exceptions, savedExceptions);

  static bool _sameExceptions(
    List<AvailabilityException> a,
    List<AvailabilityException> b,
  ) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  AvailabilityDraft copyWith({
    WeeklyAvailability? weekly,
    List<AvailabilityException>? exceptions,
    WeeklyAvailability? savedWeekly,
    List<AvailabilityException>? savedExceptions,
    bool? isSaving,
    String? Function()? errorMessage,
  }) {
    return AvailabilityDraft(
      weekly: weekly ?? this.weekly,
      exceptions: exceptions ?? this.exceptions,
      savedWeekly: savedWeekly ?? this.savedWeekly,
      savedExceptions: savedExceptions ?? this.savedExceptions,
      today: today,
      isSaving: isSaving ?? this.isSaving,
      errorMessage: errorMessage == null ? this.errorMessage : errorMessage(),
    );
  }
}

/// Full weekday name, e.g. "Monday", for [DateTime.monday] … [DateTime.sunday].
String weekdayName(int weekday) =>
    // 1 January 2024 was a Monday, so day N of that month is weekday N.
    DateFormat('EEEE').format(DateTime(2024, 1, weekday));

/// ViewModel for the Study times screen (S17, extended for M15).
///
/// It loads the saved week and date changes once, then keeps every edit in
/// a draft. [save] writes everything in one batch.
///
/// Schedule-impact review (PD-008): once study plans exist (Feature Group
/// 6), saving changed study times must first show how the plan would change.
/// No plan exists yet, so there is nothing to review.
class AvailabilityViewModel extends AsyncNotifier<AvailabilityDraft> {
  @override
  Future<AvailabilityDraft> build() async {
    final repository = ref.watch(availabilityRepositoryProvider);
    final today = DateKey.dateOnly(ref.watch(clockProvider)());
    final weekly = await repository.watchWeekly().first;
    final exceptions = await repository.watchExceptions().first;
    return AvailabilityDraft(
      weekly: weekly,
      exceptions: exceptions,
      savedWeekly: weekly,
      savedExceptions: exceptions,
      today: today,
    );
  }

  AvailabilityDraft? get _draft => state.value;

  void _update(AvailabilityDraft draft) =>
      state = AsyncData(draft.copyWith(errorMessage: () => null));

  /// Replaces one weekday's study times, and copies them to [alsoOn] days.
  /// The sheet has already checked them with [AvailabilityRules.checkDay].
  void setDay(
    int weekday,
    List<TimeWindow> windows, {
    Set<int> alsoOn = const {},
  }) {
    final draft = _draft;
    if (draft == null) return;
    var weekly = draft.weekly.withDay(weekday, windows);
    for (final other in alsoOn) {
      weekly = weekly.withDay(other, windows);
    }
    _update(draft.copyWith(weekly: weekly));
  }

  /// Adds a date change, replacing any existing change for the same date.
  void putException(AvailabilityException exception) {
    final draft = _draft;
    if (draft == null) return;
    final list = [
      for (final existing in draft.exceptions)
        if (existing.date != exception.date) existing,
      exception,
    ]..sort((a, b) => a.date.compareTo(b.date));
    _update(draft.copyWith(exceptions: list));
  }

  void removeException(DateTime date) {
    final draft = _draft;
    if (draft == null) return;
    _update(
      draft.copyWith(
        exceptions: [
          for (final existing in draft.exceptions)
            if (existing.date != date) existing,
        ],
      ),
    );
  }

  /// Saves the draft in one batch. Returns the outcome, or null when it was
  /// not saved (the reason is then in the draft's [AvailabilityDraft.errorMessage]).
  Future<WriteOutcome?> save() async {
    final draft = _draft;
    if (draft == null || draft.isSaving) return null;

    final problem = _firstProblem(draft);
    if (problem != null) {
      state = AsyncData(draft.copyWith(errorMessage: () => problem));
      return null;
    }

    // Only new or changed dates are written; dates the student removed are
    // deleted. Unchanged ones are left alone.
    final saved = {for (final e in draft.savedExceptions) e.key: e};
    final current = {for (final e in draft.exceptions) e.key: e};
    final written = [
      for (final e in draft.exceptions)
        if (saved[e.key] != e) e,
    ];
    final removed = [
      for (final key in saved.keys)
        if (!current.containsKey(key)) key,
    ];

    state = AsyncData(draft.copyWith(isSaving: true, errorMessage: () => null));
    try {
      final outcome = await ref
          .read(availabilityRepositoryProvider)
          .save(
            weekly: draft.weekly,
            exceptions: written,
            removedExceptionKeys: removed,
          );
      if (ref.mounted) {
        state = AsyncData(
          draft.copyWith(
            savedWeekly: draft.weekly,
            savedExceptions: draft.exceptions,
            isSaving: false,
            errorMessage: () => null,
          ),
        );
      }
      return outcome;
    } on DataException catch (e) {
      if (ref.mounted) {
        state = AsyncData(
          draft.copyWith(isSaving: false, errorMessage: () => e.message),
        );
      }
      return null;
    }
  }

  /// The first rule the draft breaks, in words, or null.
  String? _firstProblem(AvailabilityDraft draft) {
    for (var weekday = DateTime.monday; weekday <= DateTime.sunday; weekday++) {
      final problem = AvailabilityRules.checkDay(
        draft.weekly.windowsOn(weekday),
        dayName: weekdayName(weekday),
      );
      if (problem != null) return problem;
    }
    final saved = draft.savedExceptions.toSet();
    for (final exception in draft.exceptions) {
      if (saved.contains(exception)) continue; // unchanged history
      final problem = AvailabilityRules.checkException(
        exception,
        today: draft.today,
        dateName: DateFormat('EEEE, d MMMM').format(exception.date),
      );
      if (problem != null) return problem;
    }
    return null;
  }
}

final availabilityViewModelProvider =
    AsyncNotifierProvider.autoDispose<AvailabilityViewModel, AvailabilityDraft>(
      AvailabilityViewModel.new,
    );
