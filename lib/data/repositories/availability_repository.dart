import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tendra/data/repositories/auth_repository.dart';
import 'package:tendra/data/repositories/firestore_write.dart';
import 'package:tendra/data/services/availability_firestore_service.dart';
import 'package:tendra/domain/models/availability.dart';

/// Single source of truth for the student's study times (availability).
abstract class AvailabilityRepository {
  /// The usual week, updated live. Empty until the student saves one.
  Stream<WeeklyAvailability> watchWeekly();

  /// Date changes, earliest first, updated live.
  Stream<List<AvailabilityException>> watchExceptions();

  /// Saves the week plus the date changes in one batch.
  ///
  /// [exceptions] are written (added or replaced); [removedExceptionKeys]
  /// (yyyy-MM-dd) are deleted. Throws [DataException] on failure.
  Future<WriteOutcome> save({
    required WeeklyAvailability weekly,
    required List<AvailabilityException> exceptions,
    required List<String> removedExceptionKeys,
  });
}

class FirestoreAvailabilityRepository implements AvailabilityRepository {
  FirestoreAvailabilityRepository(this._auth, this._service);

  final AuthRepository _auth;
  final AvailabilityFirestoreService _service;

  String get _uid {
    final user = _auth.currentUser;
    if (user == null) {
      throw const DataException('You are signed out. Sign in again.');
    }
    return user.uid;
  }

  @override
  Stream<WeeklyAvailability> watchWeekly() =>
      mapFirestoreReadErrors(_service.watchWeekly(_uid), 'study times');

  @override
  Stream<List<AvailabilityException>> watchExceptions() =>
      mapFirestoreReadErrors(_service.watchExceptions(_uid), 'date changes');

  @override
  Future<WriteOutcome> save({
    required WeeklyAvailability weekly,
    required List<AvailabilityException> exceptions,
    required List<String> removedExceptionKeys,
  }) {
    return awaitFirestoreWrite(
      'weekly',
      _service.save(
        _uid,
        weekly: weekly,
        exceptions: exceptions,
        removedExceptionKeys: removedExceptionKeys,
      ),
      failureMessage: 'Could not save your study times.',
    );
  }
}

final availabilityRepositoryProvider = Provider<AvailabilityRepository>((ref) {
  return FirestoreAvailabilityRepository(
    ref.watch(authRepositoryProvider),
    AvailabilityFirestoreService(),
  );
});

/// The usual week, live. Read by Home and the plan generator.
final weeklyAvailabilityProvider =
    StreamProvider.autoDispose<WeeklyAvailability>(
      (ref) => ref.watch(availabilityRepositoryProvider).watchWeekly(),
    );

/// Date changes, live.
final availabilityExceptionsProvider =
    StreamProvider.autoDispose<List<AvailabilityException>>(
      (ref) => ref.watch(availabilityRepositoryProvider).watchExceptions(),
    );
