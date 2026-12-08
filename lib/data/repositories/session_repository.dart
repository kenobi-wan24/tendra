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
  /// become `superseded` (M17). [scope] is "all" or one exam id (PD-001).
  /// Throws [DataException] on failure.
  Future<WriteOutcome> savePlan({
    required String scope,
    required List<PlannedSession> sessions,
    required List<String> replacedSessionIds,
  });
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
  }) {
    // One plan record + new sessions + replaced sessions must fit in one
    // batch, so the plan is never half saved.
    final writes = 1 + sessions.length + replacedSessionIds.length;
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
    );
    return awaitFirestoreWrite(
      saved.id,
      saved.write,
      failureMessage: 'Could not save your study plan.',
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
