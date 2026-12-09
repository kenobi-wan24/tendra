import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:tendra/data/services/firestore_paths.dart';
import 'package:tendra/domain/models/recovery_proposal.dart';
import 'package:tendra/domain/models/study_session.dart';
import 'package:tendra/domain/scheduling/recovery_planner.dart';

/// Firestore operations for recovery proposals (DEC-001 M24). No app logic
/// lives here. Proposals are never deleted: they are the recovery history.
class RecoveryFirestoreService {
  RecoveryFirestoreService({FirebaseFirestore? firestore})
    : _override = firestore;

  final FirebaseFirestore? _override;

  FirebaseFirestore get _db => _override ?? FirebaseFirestore.instance;
  FirestorePaths get _paths => FirestorePaths(_db);

  /// Every proposal, newest first.
  Stream<List<RecoveryProposal>> watchProposals(String uid) {
    return _paths
        .recoveries(uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => [
            for (final doc in snapshot.docs)
              ?RecoveryProposal.tryFromMap(doc.id, _read(doc)),
          ],
        );
  }

  /// Stores a new pending proposal, the first time the student opens the
  /// review (M24). When [replaces] is set, the stale proposal becomes
  /// `superseded` in the same batch and the new one says why.
  ({String id, Future<void> write}) createProposal(
    String uid, {
    required RecoveryPlan plan,
    required List<String> sourceSessionIds,
    String? replaces,
    String? changeReason,
  }) {
    final ref = _paths.recoveries(uid).doc();
    final batch = _db.batch()
      ..set(ref, {
        'status': RecoveryStatus.pending.name,
        'items': [
          for (final item in plan.items)
            _itemForStorage(ProposalItem(item: item)),
        ],
        'unfit': [for (final u in plan.unfit) RecoveryProposal.unfitToMap(u)],
        'sourceSessionIds': sourceSessionIds,
        'replacesRecoveryId': ?replaces,
        'changeReason': ?changeReason,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    if (replaces != null) {
      batch.update(_paths.recoveries(uid).doc(replaces), {
        'status': RecoveryStatus.superseded.name,
        'replacedByRecoveryId': ref.id,
        'decidedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    return (id: ref.id, write: batch.commit());
  }

  /// Accept, in ONE batch: every proposed session is created as `planned`
  /// and linked to the proposal and to the sessions it recovers (O-2), and
  /// the proposal becomes `accepted`, or `modified` when the student
  /// changed a time. The missed and partly done sessions are not touched.
  Future<void> accept(
    String uid,
    String recoveryId, {
    required List<ProposalItem> items,
  }) {
    final modified = items.any((i) => i.changed);
    final batch = _db.batch();
    for (final entry in items) {
      final item = entry.item;
      batch.set(_paths.sessions(uid).doc(), {
        'examId': item.examId,
        'topicId': item.topicId,
        'plannedStart': Timestamp.fromDate(item.start),
        'plannedMinutes': item.plannedMinutes,
        'status': SessionStatus.planned.stored,
        'recoveryId': recoveryId,
        'recoveredFromSessionIds': item.sourceSessionIds,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    batch.update(_paths.recoveries(uid).doc(recoveryId), {
      'status': (modified ? RecoveryStatus.modified : RecoveryStatus.accepted)
          .name,
      'items': [for (final i in items) _itemForStorage(i)],
      'decidedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return batch.commit();
  }

  /// "Keep current plan", after the confirmation dialog (M24). Only the
  /// proposal changes; no session is moved, deleted or rescheduled.
  Future<void> reject(String uid, String recoveryId) {
    return _paths.recoveries(uid).doc(recoveryId).update({
      'status': RecoveryStatus.rejected.name,
      'decidedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  static Map<String, Object> _itemForStorage(ProposalItem item) {
    final map = item.toMap();
    return {
      ...map,
      'start': Timestamp.fromDate(map['start']! as DateTime),
    };
  }

  /// Like [readDocument], but also turns the Timestamps inside the stored
  /// items into DateTimes.
  static Map<String, Object?> _read(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final map = readDocument(doc);
    final items = map['items'];
    if (items is List) {
      map['items'] = [
        for (final item in items)
          if (item is Map)
            item.map(
              (key, value) =>
                  MapEntry(key, value is Timestamp ? value.toDate() : value),
            )
          else
            item,
      ];
    }
    return map;
  }
}
