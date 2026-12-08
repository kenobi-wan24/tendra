import 'package:cloud_firestore/cloud_firestore.dart';

/// Reads and writes the student's own profile document: `users/{uid}`.
class UserFirestoreService {
  UserFirestoreService({FirebaseFirestore? firestore}) : _override = firestore;

  final FirebaseFirestore? _override;

  FirebaseFirestore get _db => _override ?? FirebaseFirestore.instance;

  /// Creates `users/{uid}` right after sign-up.
  Future<void> createProfile({
    required String uid,
    required String fullName,
    required String email,
  }) {
    return _db.collection('users').doc(uid).set({
      'fullName': fullName,
      'email': email,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// Creates `users/{uid}` only when it does not exist yet.
  ///
  /// Used after Google Sign-In, where the same button both creates an
  /// account and signs in to an existing one.
  Future<void> createProfileIfMissing({
    required String uid,
    required String fullName,
    required String email,
  }) async {
    final snapshot = await _db.collection('users').doc(uid).get();
    if (snapshot.exists) return;
    await createProfile(uid: uid, fullName: fullName, email: email);
  }
}
