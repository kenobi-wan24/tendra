import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:tendra/data/services/firestore_paths.dart';
import 'package:tendra/domain/models/availability.dart';

/// Firestore operations for the student's study times. No app logic lives
/// here.
///
///   users/{uid}/availability/weekly                    the usual week
///   users/{uid}/availability/weekly/exceptions/{date}  date changes
class AvailabilityFirestoreService {
  AvailabilityFirestoreService({FirebaseFirestore? firestore})
    : _override = firestore;

  final FirebaseFirestore? _override;

  FirebaseFirestore get _db => _override ?? FirebaseFirestore.instance;
  FirestorePaths get _paths => FirestorePaths(_db);

  /// The usual week. A student who never saved one gets an empty week.
  Stream<WeeklyAvailability> watchWeekly(String uid) {
    return _paths
        .weeklyAvailability(uid)
        .snapshots()
        .map(
          (doc) => doc.exists
              ? WeeklyAvailability.fromMap(readDocument(doc))
              : WeeklyAvailability.empty,
        );
  }

  /// Every date change, earliest date first.
  Stream<List<AvailabilityException>> watchExceptions(String uid) {
    return _paths
        .availabilityExceptions(uid)
        .orderBy('date')
        .snapshots()
        .map(
          (snapshot) => [
            for (final doc in snapshot.docs)
              ?AvailabilityException.tryFromMap(readDocument(doc)),
          ],
        );
  }

  /// Saves the week and every date change together in ONE batched write,
  /// so the stored study times are never half updated.
  Future<void> save(
    String uid, {
    required WeeklyAvailability weekly,
    required List<AvailabilityException> exceptions,
    required List<String> removedExceptionKeys,
  }) {
    final batch = _db.batch()
      ..set(_paths.weeklyAvailability(uid), {
        ...weekly.toMap(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    for (final exception in exceptions) {
      batch.set(_paths.availabilityExceptions(uid).doc(exception.key), {
        ...exception.toMap(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    for (final key in removedExceptionKeys) {
      batch.delete(_paths.availabilityExceptions(uid).doc(key));
    }
    return batch.commit();
  }
}
