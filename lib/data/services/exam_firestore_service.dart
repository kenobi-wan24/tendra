import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:tendra/data/services/firestore_paths.dart';
import 'package:tendra/domain/models/exam.dart';

/// Firestore operations for `users/{uid}/exams`. No app logic lives here.
class ExamFirestoreService {
  ExamFirestoreService({FirebaseFirestore? firestore}) : _override = firestore;

  final FirebaseFirestore? _override;

  FirestorePaths get _paths =>
      FirestorePaths(_override ?? FirebaseFirestore.instance);

  /// All of the student's exams, soonest exam date first.
  ///
  /// (Sorting by the `yyyy-MM-dd` text sorts by date.)
  Stream<List<Exam>> watchExams(String uid) {
    return _paths
        .exams(uid)
        .orderBy('examDate')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => Exam.fromMap(doc.id, readDocument(doc)))
              .toList(),
        );
  }

  /// One exam, or null if it does not exist.
  Stream<Exam?> watchExam(String uid, String examId) {
    return _paths
        .exams(uid)
        .doc(examId)
        .snapshots()
        .map(
          (doc) => doc.exists ? Exam.fromMap(doc.id, readDocument(doc)) : null,
        );
  }

  /// Creates a new exam document.
  ///
  /// The id is chosen on the phone first, so it is known straight away even
  /// when the write is still waiting for the network.
  ({String id, Future<void> write}) createExam(String uid, ExamInput input) {
    final doc = _paths.exams(uid).doc();
    final write = doc.set({
      ...input.toMap(),
      'status': ExamStatus.active.name,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return (id: doc.id, write: write);
  }
}
