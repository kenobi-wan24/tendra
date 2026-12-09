import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tendra/data/repositories/auth_repository.dart';
import 'package:tendra/data/repositories/firestore_write.dart';
import 'package:tendra/data/services/firestore_paths.dart';
import 'package:tendra/domain/models/study_session.dart';

/// The student's preferences, stored at `users/{uid}/settings/preferences`
/// (M21: settings live under users/{uid}). For now: the timer mode.
abstract class PreferencesRepository {
  /// The timer mode, live. "Stop at the planned time" until they choose.
  Stream<TimerMode> watchTimerMode();

  /// Throws [DataException] on failure.
  Future<WriteOutcome> setTimerMode(TimerMode mode);
}

class FirestorePreferencesRepository implements PreferencesRepository {
  FirestorePreferencesRepository(this._auth, {FirebaseFirestore? firestore})
    : _override = firestore;

  final AuthRepository _auth;
  final FirebaseFirestore? _override;

  DocumentReference<Map<String, dynamic>> get _doc {
    final user = _auth.currentUser;
    if (user == null) {
      throw const DataException('You are signed out. Sign in again.');
    }
    return FirestorePaths(
      _override ?? FirebaseFirestore.instance,
    ).preferences(user.uid);
  }

  @override
  Stream<TimerMode> watchTimerMode() => mapFirestoreReadErrors(
    _doc.snapshots().map(
      (doc) => TimerMode.fromStored(doc.data()?['timerMode']),
    ),
    'preferences',
  );

  @override
  Future<WriteOutcome> setTimerMode(TimerMode mode) => awaitFirestoreWrite(
    'preferences',
    _doc.set({
      'timerMode': mode.stored,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true)),
    failureMessage: 'Could not save your timer setting.',
  );
}

final preferencesRepositoryProvider = Provider<PreferencesRepository>(
  (ref) => FirestorePreferencesRepository(ref.watch(authRepositoryProvider)),
);

/// The timer mode, live.
final timerModeProvider = StreamProvider.autoDispose<TimerMode>(
  (ref) => ref.watch(preferencesRepositoryProvider).watchTimerMode(),
);
