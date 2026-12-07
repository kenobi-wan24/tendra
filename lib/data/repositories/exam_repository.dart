import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tendra/data/repositories/auth_repository.dart';
import 'package:tendra/data/repositories/firestore_write.dart';
import 'package:tendra/data/services/exam_firestore_service.dart';
import 'package:tendra/domain/models/exam.dart';

/// Single source of truth for the signed-in student's exams.
///
/// Minimal for now (create and read). Edit, archive, restore and delete
/// come with the full exam-management task.
abstract class ExamRepository {
  /// All exams, soonest first. Emits again whenever they change.
  Stream<List<Exam>> watchExams();

  /// One exam (null if it does not exist).
  Stream<Exam?> watchExam(String examId);

  /// Throws [DataException] on failure.
  Future<WriteOutcome> createExam(ExamInput input);
}

class FirestoreExamRepository implements ExamRepository {
  FirestoreExamRepository(this._auth, this._service);

  final AuthRepository _auth;
  final ExamFirestoreService _service;

  /// Every exam path starts with the signed-in student's uid.
  String get _uid {
    final user = _auth.currentUser;
    if (user == null) {
      throw const DataException('You are signed out. Sign in again.');
    }
    return user.uid;
  }

  @override
  Stream<List<Exam>> watchExams() =>
      mapFirestoreReadErrors(_service.watchExams(_uid), 'exams');

  @override
  Stream<Exam?> watchExam(String examId) =>
      mapFirestoreReadErrors(_service.watchExam(_uid, examId), 'exam');

  @override
  Future<WriteOutcome> createExam(ExamInput input) {
    final created = _service.createExam(_uid, input);
    return awaitFirestoreWrite(
      created.id,
      created.write,
      failureMessage: 'Could not save this exam.',
    );
  }
}

final examRepositoryProvider = Provider<ExamRepository>((ref) {
  return FirestoreExamRepository(
    ref.watch(authRepositoryProvider),
    ExamFirestoreService(),
  );
});
