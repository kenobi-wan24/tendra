import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:tendra/data/services/firestore_paths.dart';
import 'package:tendra/domain/models/study_session.dart';
import 'package:tendra/domain/scheduling/plan_generator.dart';

/// Firestore operations for study sessions and plans. No app logic lives
/// here.
class SessionFirestoreService {
  SessionFirestoreService({FirebaseFirestore? firestore})
    : _override = firestore;

  final FirebaseFirestore? _override;

  FirebaseFirestore get _db => _override ?? FirebaseFirestore.instance;
  FirestorePaths get _paths => FirestorePaths(_db);

  /// Every session, earliest planned start first.
  Stream<List<StudySession>> watchSessions(String uid) {
    return _paths
        .sessions(uid)
        .orderBy('plannedStart')
        .snapshots()
        .map(
          (snapshot) => [
            for (final doc in snapshot.docs)
              ?StudySession.tryFromMap(doc.id, readDocument(doc)),
          ],
        );
  }

  /// Most writes one batch may hold (a Firestore limit).
  static const maxBatchWrites = 500;

  /// Saves a reviewed plan in ONE batched write:
  /// - a plan record,
  /// - every new session, as `planned`,
  /// - every replaced session, changed to `superseded` (never deleted).
  ///
  /// Returns the new plan's id and the write.
  ({String id, Future<void> write}) savePlan(
    String uid, {
    required String scope,
    required List<PlannedSession> sessions,
    required List<String> replacedSessionIds,
    List<String> pendingRecoveryIds = const [],
  }) {
    final plan = _paths.plans(uid).doc();
    final batch = _db.batch()
      ..set(plan, {
        'scope': scope,
        'sessionCount': sessions.length,
        'plannedMinutes': sessions.fold(0, (total, s) => total + s.minutes),
        'createdAt': FieldValue.serverTimestamp(),
      });
    for (final session in sessions) {
      batch.set(_paths.sessions(uid).doc(), {
        'examId': session.examId,
        'topicId': session.topicId,
        // Stored as a UTC timestamp; shown in local time (CLAUDE.md §4).
        'plannedStart': Timestamp.fromDate(session.start),
        'plannedMinutes': session.minutes,
        'status': SessionStatus.planned.stored,
        'planId': plan.id,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    for (final id in replacedSessionIds) {
      batch.update(_paths.sessions(uid).doc(id), {
        'status': SessionStatus.superseded.stored,
        'supersededByPlanId': plan.id,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    // A new plan replaces a pending recovery proposal (O-3, M24).
    for (final id in pendingRecoveryIds) {
      batch.update(_paths.recoveries(uid).doc(id), {
        'status': 'superseded',
        'supersededByPlanId': plan.id,
        'decidedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    return (id: plan.id, write: batch.commit());
  }

  // ---- Focus timer (M8, M20 transitions) ----

  DocumentReference<Map<String, dynamic>> _session(String uid, String id) =>
      _paths.sessions(uid).doc(id);

  /// planned -> in_progress.
  Future<void> start(String uid, String id, DateTime at) =>
      _session(uid, id).update({
        'status': SessionStatus.inProgress.stored,
        'startedAt': Timestamp.fromDate(at),
        'pausedSeconds': 0,
        'updatedAt': FieldValue.serverTimestamp(),
      });

  /// Pauses a running session.
  Future<void> pause(String uid, String id, DateTime at) =>
      _session(uid, id).update({
        'pausedAt': Timestamp.fromDate(at),
        'updatedAt': FieldValue.serverTimestamp(),
      });

  /// Resumes: the pause is added to [pausedSeconds].
  Future<void> resume(String uid, String id, int pausedSeconds) =>
      _session(uid, id).update({
        'pausedAt': FieldValue.delete(),
        'pausedSeconds': pausedSeconds,
        'updatedAt': FieldValue.serverTimestamp(),
      });

  /// in_progress -> completed (Finish) or partial (End early).
  Future<void> end(
    String uid,
    String id, {
    required SessionStatus status,
    required int focusedMinutes,
    required DateTime at,
  }) => _session(uid, id).update({
    'status': status.stored,
    'focusedMinutes': focusedMinutes,
    'endedAt': Timestamp.fromDate(at),
    'pausedAt': FieldValue.delete(),
    'updatedAt': FieldValue.serverTimestamp(),
  });

  /// in_progress -> interrupted: the app closed while the timer ran.
  Future<void> markInterrupted(String uid, String id, DateTime at) =>
      _session(uid, id).update({
        'status': SessionStatus.interrupted.stored,
        'interruptedAt': Timestamp.fromDate(at),
        'updatedAt': FieldValue.serverTimestamp(),
      });

  /// interrupted -> completed or partial, as the student confirms. The
  /// interruption time stays in the history (O-1).
  Future<void> confirmInterrupted(
    String uid,
    String id, {
    required SessionStatus status,
    required int focusedMinutes,
    required DateTime at,
  }) => _session(uid, id).update({
    'status': status.stored,
    'focusedMinutes': focusedMinutes,
    'endedAt': Timestamp.fromDate(at),
    'updatedAt': FieldValue.serverTimestamp(),
  });

  // ---- Passed sessions (M16): the student confirms what happened ----

  /// planned (time passed) -> missed, partial or completed, with the
  /// focused minutes the student confirmed (0 for missed).
  Future<void> confirmPassed(
    String uid,
    String id, {
    required SessionStatus status,
    required int focusedMinutes,
    required DateTime at,
  }) => _session(uid, id).update({
    'status': status.stored,
    'focusedMinutes': focusedMinutes,
    'confirmedAt': Timestamp.fromDate(at),
    'updatedAt': FieldValue.serverTimestamp(),
  });

  /// Marks every session in [ids] missed in ONE batched write, so the
  /// bulk action is never half applied.
  Future<void> markAllMissed(String uid, List<String> ids, DateTime at) {
    final batch = _db.batch();
    for (final id in ids) {
      batch.update(_session(uid, id), {
        'status': SessionStatus.missed.stored,
        'focusedMinutes': 0,
        'confirmedAt': Timestamp.fromDate(at),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    return batch.commit();
  }
}
