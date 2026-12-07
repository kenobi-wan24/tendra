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
}
