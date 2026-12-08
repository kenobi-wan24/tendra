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
  }) {
    final plan = _paths.plans(uid).doc();
    final batch = _db.batch()
      ..set(plan, {
        'scope': scope,
        'sessionCount': sessions.length,
        'plannedMinutes': sessions.fold(0, (sum, s) => sum + s.minutes),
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
    return (id: plan.id, write: batch.commit());
  }
}
