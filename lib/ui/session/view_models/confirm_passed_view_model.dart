import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tendra/data/repositories/firestore_write.dart';
import 'package:tendra/data/repositories/session_repository.dart';
import 'package:tendra/domain/models/study_session.dart';
import 'package:tendra/ui/session/view_models/focus_session_view_model.dart';
import 'package:tendra/utils/clock.dart';

/// What the student says happened to a session whose planned time passed
/// without the timer (MVP step 9, M16, H10).
enum PassedOutcome {
  missed(SessionStatus.missed),
  partlyDone(SessionStatus.partial),
  done(SessionStatus.completed);

  const PassedOutcome(this.status);

  final SessionStatus status;

  /// Missed credits nothing; the other two need confirmed minutes.
  bool get needsMinutes => this != missed;
}

/// Confirms passed sessions, one at a time or all as missed.
///
/// Rules (approved 9 Dec 2026):
/// - Only confirmed focused minutes count. The planned length may be shown
///   as a suggestion, but the student confirms or edits the number; it is
///   never credited on its own.
/// - "Mark all as missed" changes only sessions that still need
///   confirmation at the moment it is applied, in one batch.
class ConfirmPassedViewModel extends Notifier<FocusSessionState> {
  static const maxMinutes = 600; // the limit in firestore.rules

  @override
  FocusSessionState build() => const FocusSessionState();

  /// The session as stored now, if it still needs confirmation.
  StudySession? _stillPassed(String sessionId, DateTime now) {
    final sessions = ref.read(sessionsProvider).value ?? const [];
    for (final session in sessions) {
      if (session.id == sessionId) {
        return session.needsConfirmation(now) ? session : null;
      }
    }
    return null;
  }

  /// Returns true when saved; otherwise the message is in the state.
  Future<bool> confirm(
    String sessionId, {
    required PassedOutcome outcome,
    int focusedMinutes = 0,
  }) async {
    if (state.isWorking) return false;
    if (outcome.needsMinutes &&
        (focusedMinutes < 1 || focusedMinutes > maxMinutes)) {
      state = state.copyWith(
        errorMessage: () =>
            'Enter the minutes you focused, from 1 to $maxMinutes.',
      );
      return false;
    }
    final now = ref.read(clockProvider)();
    if (_stillPassed(sessionId, now) == null) {
      state = state.copyWith(
        errorMessage: () => 'This session no longer needs confirming.',
      );
      return false;
    }
    return _run(
      () => ref
          .read(sessionRepositoryProvider)
          .confirmPassed(
            sessionId,
            status: outcome.status,
            focusedMinutes: outcome.needsMinutes ? focusedMinutes : 0,
            at: now,
          ),
    );
  }

  /// Marks every session in [sessionIds] that still needs confirmation as
  /// missed. Returns how many were marked, or null on failure.
  Future<int?> markAllMissed(List<String> sessionIds) async {
    if (state.isWorking) return null;
    final now = ref.read(clockProvider)();
    final eligible = [
      for (final id in sessionIds)
        if (_stillPassed(id, now) != null) id,
    ];
    if (eligible.isEmpty) return 0;
    final saved = await _run(
      () => ref.read(sessionRepositoryProvider).markAllMissed(eligible, now),
    );
    return saved ? eligible.length : null;
  }

  Future<bool> _run(Future<WriteOutcome> Function() write) async {
    state = state.copyWith(isWorking: true, errorMessage: () => null);
    try {
      await write();
      if (ref.mounted) state = state.copyWith(isWorking: false);
      return true;
    } on DataException catch (e) {
      if (ref.mounted) {
        state = state.copyWith(isWorking: false, errorMessage: () => e.message);
      }
      return false;
    }
  }
}

final confirmPassedViewModelProvider =
    NotifierProvider.autoDispose<ConfirmPassedViewModel, FocusSessionState>(
      ConfirmPassedViewModel.new,
    );
