import 'package:cloud_firestore/cloud_firestore.dart';

/// Turns a Firestore document into a plain map the pure-Dart domain models
/// can read: every [Timestamp] becomes a [DateTime].
///
/// A just-saved document whose server time is not confirmed yet has `null`
/// timestamps for a moment; the models accept that.
Map<String, Object?> readDocument(DocumentSnapshot<Map<String, dynamic>> doc) {
  final data = doc.data() ?? const <String, dynamic>{};
  return data.map(
    (key, value) => MapEntry(key, value is Timestamp ? value.toDate() : value),
  );
}

/// Every user-owned collection path in one place.
///
/// All data lives under `users/{uid}`, and the security rules only let a
/// signed-in student reach their own `uid`.
class FirestorePaths {
  const FirestorePaths(this.db);

  final FirebaseFirestore db;

  DocumentReference<Map<String, dynamic>> user(String uid) =>
      db.collection('users').doc(uid);

  CollectionReference<Map<String, dynamic>> exams(String uid) =>
      user(uid).collection('exams');

  CollectionReference<Map<String, dynamic>> topics(String uid, String examId) =>
      exams(uid).doc(examId).collection('topics');

  /// The usual week: one document, `users/{uid}/availability/weekly`.
  DocumentReference<Map<String, dynamic>> weeklyAvailability(String uid) =>
      user(uid).collection('availability').doc('weekly');

  /// Date changes, one document per date (id = yyyy-MM-dd).
  CollectionReference<Map<String, dynamic>> availabilityExceptions(
    String uid,
  ) => weeklyAvailability(uid).collection('exceptions');

  /// Study sessions (M20). Never deleted: replaced ones become superseded.
  CollectionReference<Map<String, dynamic>> sessions(String uid) =>
      user(uid).collection('sessions');

  /// One record per generated plan, so superseded sessions can point to
  /// the plan that replaced them (M17, G4).
  CollectionReference<Map<String, dynamic>> plans(String uid) =>
      user(uid).collection('plans');

  /// Recovery proposals and their outcomes (M24). Never deleted: they are
  /// the recovery history.
  CollectionReference<Map<String, dynamic>> recoveries(String uid) =>
      user(uid).collection('recoveries');

  /// The student's preferences, e.g. the timer mode (M21).
  DocumentReference<Map<String, dynamic>> preferences(String uid) =>
      user(uid).collection('settings').doc('preferences');
}
