import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tendra/data/repositories/auth_repository.dart';
import 'package:tendra/data/repositories/firestore_write.dart';
import 'package:tendra/data/services/recovery_firestore_service.dart';
import 'package:tendra/domain/models/recovery_proposal.dart';
import 'package:tendra/domain/scheduling/recovery_planner.dart';

/// Single source of truth for recovery proposals (DEC-001 M24).
abstract class RecoveryRepository {
  /// Every proposal, newest first, updated live.
  Stream<List<RecoveryProposal>> watchProposals();

  /// Stores a pending proposal. With [replaces], the stale one becomes
  /// `superseded` in the same write, and [changeReason] says why.
  Future<WriteOutcome> createProposal({
    required RecoveryPlan plan,
    required List<String> sourceSessionIds,
    String? replaces,
    String? changeReason,
  });

  /// Creates the new sessions and marks the proposal accepted (or
  /// modified) in one write.
  Future<WriteOutcome> accept(String recoveryId, List<ProposalItem> items);

  /// Marks the proposal rejected. Nothing else changes.
  Future<WriteOutcome> reject(String recoveryId);
}

class FirestoreRecoveryRepository implements RecoveryRepository {
  FirestoreRecoveryRepository(this._auth, this._service);

  final AuthRepository _auth;
  final RecoveryFirestoreService _service;

  /// Most new sessions one accept may create (a Firestore batch holds 500).
  static const maxItems = 100;

  String get _uid {
    final user = _auth.currentUser;
    if (user == null) {
      throw const DataException('You are signed out. Sign in again.');
    }
    return user.uid;
  }

  static const _failure = 'Could not save your new times.';

  @override
  Stream<List<RecoveryProposal>> watchProposals() => mapFirestoreReadErrors(
    _service.watchProposals(_uid),
    'recovery proposals',
  );

  @override
  Future<WriteOutcome> createProposal({
    required RecoveryPlan plan,
    required List<String> sourceSessionIds,
    String? replaces,
    String? changeReason,
  }) {
    if (plan.items.length > maxItems) {
      throw const DataException(
        'There is too much to move at once. Plan one exam at a time.',
      );
    }
    final saved = _service.createProposal(
      _uid,
      plan: plan,
      sourceSessionIds: sourceSessionIds,
      replaces: replaces,
      changeReason: changeReason,
    );
    return awaitFirestoreWrite(
      saved.id,
      saved.write,
      failureMessage: _failure,
    );
  }

  @override
  Future<WriteOutcome> accept(String recoveryId, List<ProposalItem> items) {
    if (items.length > maxItems) {
      throw const DataException(
        'There is too much to move at once. Plan one exam at a time.',
      );
    }
    return awaitFirestoreWrite(
      recoveryId,
      _service.accept(_uid, recoveryId, items: items),
      failureMessage: _failure,
    );
  }

  @override
  Future<WriteOutcome> reject(String recoveryId) => awaitFirestoreWrite(
    recoveryId,
    _service.reject(_uid, recoveryId),
    failureMessage: 'Could not save your choice.',
  );
}

final recoveryRepositoryProvider = Provider<RecoveryRepository>((ref) {
  return FirestoreRecoveryRepository(
    ref.watch(authRepositoryProvider),
    RecoveryFirestoreService(),
  );
});

/// Every recovery proposal, live (recovery history).
final recoveryProposalsProvider =
    StreamProvider.autoDispose<List<RecoveryProposal>>(
      (ref) => ref.watch(recoveryRepositoryProvider).watchProposals(),
    );
