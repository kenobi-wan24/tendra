import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tendra/data/repositories/auth_repository.dart';
import 'package:tendra/data/repositories/firestore_write.dart';
import 'package:tendra/data/services/session_firestore_service.dart';
import 'package:tendra/domain/models/study_session.dart';
import 'package:tendra/domain/scheduling/plan_generator.dart';

/// Single source of truth for study sessions and saved plans.
abstract class SessionRepository {
  /// Every session, earliest first, updated live.
  Stream<List<StudySession>> watchSessions();

  /// Saves a plan the student reviewed, in one batch. [replacedSessionIds]
  /// become `superseded` (M17), and so do [pendingRecoveryIds] (O-3).
  /// [scope] is "all" or one exam id (PD-001). Throws [DataException] on
  /// failure.
  Future<WriteOutcome> savePlan({
    required String scope,
    required List<PlannedSession> sessions,
    required List<String> replacedSessionIds,
    List<String> pendingRecoveryIds = const [],
  });

  // ---- Focus timer (M8). Each throws [DataException] on failure. ----

  Future<WriteOutcome> startSession(String id, DateTime at);
  Future<WriteOutcome> pauseSession(String id, DateTime at);
  Future<WriteOutcome> resumeSession(String id, int pausedSeconds);

  /// [status] is completed (Finish) or partial (End early).
  Future<WriteOutcome> endSession(
    String id, {
    required SessionStatus status,
    required int focusedMinutes,
    required DateTime at,
  });

  Future<WriteOutcome> markInterrupted(String id, DateTime at);

  /// [status] is completed or partial, as the student confirms.
  Future<WriteOutcome> confirmInterrupted(
    String id, {
    required SessionStatus status,
    required int focusedMinutes,
    required DateTime at,
  });

  // ---- Passed sessions (M16). Each throws [DataException] on failure. ----

  /// A planned session whose time passed: [status] is missed (0 minutes),
  /// partial or completed, with the minutes the student confirmed.
  Future<WriteOutcome> confirmPassed(
    String id, {
    required SessionStatus status,
    required int focusedMinutes,
    required DateTime at,
  });

  /// Marks every session in [ids] missed, in one batch.
  Future<WriteOutcome> markAllMissed(List<String> ids, DateTime at);
}

class FirestoreSessionRepository implements SessionRepository {
  FirestoreSessionRepository(this._auth, this._service);

  final AuthRepository _auth;
  final SessionFirestoreService _service;

  String get _uid {
    final user = _auth.currentUser;
    if (user == null) {
      throw const DataException('You are signed out. Sign in again.');
    }
    return user.uid;
  }

  @override
  Stream<List<StudySession>> watchSessions() =>
      mapFirestoreReadErrors(_service.watchSessions(_uid), 'study sessions');

  @override
  Future<WriteOutcome> savePlan({
    required String scope,
    required List<PlannedSession> sessions,
    required List<String> replacedSessionIds,
    List<String> pendingRecoveryIds = const [],
  }) {
    // One plan record + new sessions + replaced sessions must fit in one
    // batch, so the plan is never half saved.
    final writes =
        1 +
        sessions.length +
        replacedSessionIds.length +
        pendingRecoveryIds.length;
    if (writes > SessionFirestoreService.maxBatchWrites) {
      throw const DataException(
        'This plan is too large to save in one go. Plan one exam at a time.',
      );
    }
    final saved = _service.savePlan(
      _uid,
      scope: scope,
      sessions: sessions,
      replacedSessionIds: replacedSessionIds,
      pendingRecoveryIds: pendingRecoveryIds,
    );
    return awaitFirestoreWrite(
      saved.id,
      saved.write,
      failureMessage: 'Could not save your study plan.',
    );
  }

  Future<WriteOutcome> _write(String id, Future<void> write) =>
      awaitFirestoreWrite(
        id,
        write,
        failureMessage: 'Could not save this session.',
      );

  @override
  Future<WriteOutcome> startSession(String id, DateTime at) =>
      _write(id, _service.start(_uid, id, at));

  @override
  Future<WriteOutcome> pauseSession(String id, DateTime at) =>
      _write(id, _service.pause(_uid, id, at));

  @override
  Future<WriteOutcome> resumeSession(String id, int pausedSeconds) =>
      _write(id, _service.resume(_uid, id, pausedSeconds));

  @override
  Future<WriteOutcome> endSession(
    String id, {
    required SessionStatus status,
    required int focusedMinutes,
    required DateTime at,
  }) => _write(
    id,
    _service.end(
      _uid,
      id,
      status: status,
      focusedMinutes: focusedMinutes,
      at: at,
    ),
  );

  @override
  Future<WriteOutcome> markInterrupted(String id, DateTime at) =>
      _write(id, _service.markInterrupted(_uid, id, at));

  @override
  Future<WriteOutcome> confirmInterrupted(
    String id, {
    required SessionStatus status,
    required int focusedMinutes,
    required DateTime at,
  }) => _write(
    id,
    _service.confirmInterrupted(
      _uid,
      id,
      status: status,
      focusedMinutes: focusedMinutes,
      at: at,
    ),
  );

  @override
  Future<WriteOutcome> confirmPassed(
    String id, {
    required SessionStatus status,
    required int focusedMinutes,
    required DateTime at,
  }) => _write(
    id,
    _service.confirmPassed(
      _uid,
      id,
      status: status,
      focusedMinutes: focusedMinutes,
      at: at,
    ),
  );

  @override
  Future<WriteOutcome> markAllMissed(List<String> ids, DateTime at) {
    if (ids.length > SessionFirestoreService.maxBatchWrites) {
      throw const DataException(
        'Too many sessions to mark at once. Confirm them one by one.',
      );
    }
    return awaitFirestoreWrite(
      ids.isEmpty ? '' : ids.first,
      _service.markAllMissed(_uid, ids, at),
      failureMessage: 'Could not save these sessions.',
    );
  }
}

final sessionRepositoryProvider = Provider<SessionRepository>((ref) {
  return FirestoreSessionRepository(
    ref.watch(authRepositoryProvider),
    SessionFirestoreService(),
  );
});

/// Every session, live. Read by Home, the plan screens and (later) the
/// schedule, timer and progress screens.
final sessionsProvider = StreamProvider.autoDispose<List<StudySession>>(
  (ref) => ref.watch(sessionRepositoryProvider).watchSessions(),
);
