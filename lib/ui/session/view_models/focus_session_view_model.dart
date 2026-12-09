import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tendra/data/repositories/firestore_write.dart';
import 'package:tendra/data/repositories/preferences_repository.dart';
import 'package:tendra/data/repositories/session_repository.dart';
import 'package:tendra/data/repositories/topic_repository.dart';
import 'package:tendra/domain/models/study_session.dart';
import 'package:tendra/domain/scheduling/study_progress.dart';
import 'package:tendra/ui/topics/view_models/topics_view_model.dart';
import 'package:tendra/utils/clock.dart';

/// Sessions whose timer was started or opened during THIS run of the app.
///
/// A session stored as `in_progress` that is not in this set was left
/// running when the app closed: it is interrupted (M8).
class ActiveRunNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => const {};

  void add(String sessionId) => state = {...state, sessionId};
}

final activeRunProvider = NotifierProvider<ActiveRunNotifier, Set<String>>(
  ActiveRunNotifier.new,
);

/// What happened when a session was saved, in facts only (D3: no praise,
/// no invented stats).
class SessionSummary {
  const SessionSummary({
    required this.focusedMinutes,
    required this.completed,
    required this.examId,
    required this.topicId,
    required this.grewLeaf,
    required this.leavesTotal,
    required this.reachedEstimate,
  });

  final int focusedMinutes;

  /// True for Finish, false for End early (partly done).
  final bool completed;
  final String examId;
  final String topicId;

  /// This session grew a leaf (M23: completed, 15+ focused minutes).
  final bool grewLeaf;

  /// The exam's leaves after this session.
  final int leavesTotal;

  /// The topic's credited minutes now reach its estimate, and the student
  /// has not marked it complete yet: offer to (never automatic, PD-002).
  final bool reachedEstimate;
}

class FocusSessionState {
  const FocusSessionState({
    this.isWorking = false,
    this.errorMessage,
    this.keepGoingThisTime = false,
    this.summary,
    this.topicMarkedComplete = false,
  });

  final bool isWorking;
  final String? errorMessage;

  /// "Keep going" was chosen at the time-up pause for this session only.
  final bool keepGoingThisTime;

  /// Set once the session was finished or ended early.
  final SessionSummary? summary;
  final bool topicMarkedComplete;

  FocusSessionState copyWith({
    bool? isWorking,
    String? Function()? errorMessage,
    bool? keepGoingThisTime,
    SessionSummary? summary,
    bool? topicMarkedComplete,
  }) => FocusSessionState(
    isWorking: isWorking ?? this.isWorking,
    errorMessage: errorMessage == null ? this.errorMessage : errorMessage(),
    keepGoingThisTime: keepGoingThisTime ?? this.keepGoingThisTime,
    summary: summary ?? this.summary,
    topicMarkedComplete: topicMarkedComplete ?? this.topicMarkedComplete,
  );
}

/// ViewModel for one focus session (M8): start, pause, resume, finish, end
/// early, and the time-up pause.
class FocusSessionViewModel extends Notifier<FocusSessionState> {
  FocusSessionViewModel(this.sessionId);

  final String sessionId;

  @override
  FocusSessionState build() => const FocusSessionState();

  DateTime get _now => ref.read(clockProvider)();
  SessionRepository get _sessions => ref.read(sessionRepositoryProvider);

  StudySession? _session() {
    final list = ref.read(sessionsProvider).value ?? const [];
    for (final session in list) {
      if (session.id == sessionId) return session;
    }
    return null;
  }

  /// Runs one write, showing its error message if it fails.
  Future<bool> _run(Future<WriteOutcome> Function() write) async {
    if (state.isWorking) return false;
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

  /// The timer screen is showing this session in this run of the app.
  void markOpenedInThisRun() =>
      ref.read(activeRunProvider.notifier).add(sessionId);

  Future<void> start() async {
    markOpenedInThisRun();
    await _run(() => _sessions.startSession(sessionId, _now));
  }

  Future<void> pause() => _run(() => _sessions.pauseSession(sessionId, _now));

  Future<void> resume() async {
    final session = _session();
    final pausedAt = session?.pausedAt;
    if (session == null || pausedAt == null) return;
    final more = _now.difference(pausedAt).inSeconds;
    await _run(
      () => _sessions.resumeSession(
        sessionId,
        session.pausedSeconds + (more < 0 ? 0 : more),
      ),
    );
  }

  /// At the time-up pause: keep counting for this session only.
  Future<void> keepGoing() async {
    state = state.copyWith(keepGoingThisTime: true);
    await resume();
  }

  /// "Stop at the planned time": pauses exactly when the planned minutes
  /// are reached. The screen calls this on every tick.
  Future<void> pauseIfTimeIsUp(TimerMode mode) async {
    if (mode != TimerMode.stopAtPlanned || state.keepGoingThisTime) return;
    final session = _session();
    final started = session?.startedAt;
    if (session == null ||
        started == null ||
        session.status != SessionStatus.inProgress ||
        session.isPaused) {
      return;
    }
    final planned = session.plannedMinutes * 60;
    if (session.focusedSecondsAt(_now) < planned) return;
    // Pause at the moment the planned time ran out, not a tick later.
    final at = started.add(Duration(seconds: session.pausedSeconds + planned));
    await _run(() => _sessions.pauseSession(sessionId, at));
  }

  Future<void> setTimerMode(TimerMode mode) =>
      _run(() => ref.read(preferencesRepositoryProvider).setTimerMode(mode));

  /// Finish (completed) or End early (partial). Saves the actual focused
  /// minutes, separate from the planned ones (M8).
  Future<void> end({required bool completed}) async {
    final session = _session();
    // Only a running session can be finished, once (M23 rule 10; the
    // security rules refuse a second save too).
    if (session == null || session.status != SessionStatus.inProgress) return;
    final now = _now;
    final focused = session.focusedSecondsAt(now) ~/ 60;
    final ok = await _run(
      () => _sessions.endSession(
        sessionId,
        status: completed ? SessionStatus.completed : SessionStatus.partial,
        focusedMinutes: focused,
        at: now,
      ),
    );
    if (!ok || !ref.mounted) return;
    state = state.copyWith(
      summary: _summarise(session, focused, completed: completed, now: now),
    );
  }

  /// The facts after saving: minutes, leaves, and whether to offer
  /// completing the topic.
  SessionSummary _summarise(
    StudySession session,
    int focused, {
    required bool completed,
    required DateTime now,
  }) {
    final saved = StudySession(
      id: session.id,
      examId: session.examId,
      topicId: session.topicId,
      plannedStart: session.plannedStart,
      plannedMinutes: session.plannedMinutes,
      status: completed ? SessionStatus.completed : SessionStatus.partial,
      focusedMinutes: focused,
      endedAt: now,
    );
    final others = [
      for (final s
          in ref.read(sessionsProvider).value ?? const <StudySession>[])
        if (s.id != session.id) s,
    ];
    final all = [...others, saved];
    final leaves = StudyProgress.leavesForExam(all, session.examId, now);
    final credited = StudyProgress.creditedByTopic(all)[session.topicId] ?? 0;
    final topics =
        ref.read(topicsViewModelProvider(session.examId)).value ?? const [];
    final topic = topics.where((t) => t.id == session.topicId).firstOrNull;
    return SessionSummary(
      focusedMinutes: focused,
      completed: completed,
      examId: session.examId,
      topicId: session.topicId,
      grewLeaf: StudyProgress.growsLeaf(saved),
      leavesTotal: leaves.total,
      reachedEstimate:
          topic != null &&
          !topic.completionConfirmed &&
          credited >= topic.estimatedMinutes,
    );
  }

  /// The student marks the topic complete (PD-002).
  Future<void> markTopicComplete() async {
    final summary = state.summary;
    if (summary == null) return;
    final ok = await _run(
      () => ref
          .read(topicRepositoryProvider)
          .setCompletion(summary.examId, summary.topicId, complete: true),
    );
    if (ok && ref.mounted) {
      state = state.copyWith(topicMarkedComplete: true);
    }
  }
}

final focusSessionViewModelProvider = NotifierProvider.autoDispose
    .family<FocusSessionViewModel, FocusSessionState, String>(
      FocusSessionViewModel.new,
    );

/// Runs once per app run: any session still `in_progress` that this run did
/// not open was left when the app closed, so it becomes `interrupted` and
/// the student is asked what happened (M8, O-1).
class InterruptionCheck extends Notifier<bool> {
  @override
  bool build() => false;

  Future<void> run(List<StudySession> sessions) async {
    if (state) return;
    state = true;
    final opened = ref.read(activeRunProvider);
    final now = ref.read(clockProvider)();
    for (final session in sessions) {
      if (session.status == SessionStatus.inProgress &&
          !opened.contains(session.id)) {
        try {
          await ref
              .read(sessionRepositoryProvider)
              .markInterrupted(session.id, now);
        } on DataException {
          // Tried again on the next app start.
        }
      }
    }
  }
}

final interruptionCheckProvider = NotifierProvider<InterruptionCheck, bool>(
  InterruptionCheck.new,
);

/// Confirms what happened in an interrupted session (O-1): finished, or
/// partly done, with the focused minutes the student enters. The
/// interruption itself stays in the session's history.
class ConfirmInterruptionViewModel extends Notifier<FocusSessionState> {
  @override
  FocusSessionState build() => const FocusSessionState();

  /// Returns true when saved; otherwise the message is in the state.
  Future<bool> confirm(
    String sessionId, {
    required bool completed,
    required int focusedMinutes,
  }) async {
    if (state.isWorking) return false;
    state = state.copyWith(isWorking: true, errorMessage: () => null);
    try {
      await ref
          .read(sessionRepositoryProvider)
          .confirmInterrupted(
            sessionId,
            status: completed ? SessionStatus.completed : SessionStatus.partial,
            focusedMinutes: focusedMinutes,
            at: ref.read(clockProvider)(),
          );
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

final confirmInterruptionViewModelProvider =
    NotifierProvider.autoDispose<
      ConfirmInterruptionViewModel,
      FocusSessionState
    >(ConfirmInterruptionViewModel.new);
