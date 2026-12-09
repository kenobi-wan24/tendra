import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:tendra/data/services/firestore_paths.dart';
import 'package:tendra/domain/models/topic.dart';

/// Firestore operations for study topics:
/// `users/{uid}/exams/{examId}/topics/{topicId}`.
///
/// This is the Create / Read / Update / Delete layer for the Study Topic
/// Management feature. UI code never builds Firestore maps or paths.
class TopicFirestoreService {
  TopicFirestoreService({FirebaseFirestore? firestore}) : _override = firestore;

  final FirebaseFirestore? _override;

  FirestorePaths get _paths =>
      FirestorePaths(_override ?? FirebaseFirestore.instance);

  /// READ: the exam's topics in the order they were added, updated live
  /// whenever a topic is created, edited or deleted.
  Stream<List<Topic>> watchTopics(String uid, String examId) {
    return _paths
        .topics(uid, examId)
        .orderBy('createdAt')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => Topic.fromMap(doc.id, readDocument(doc)))
              .toList(),
        );
  }

  /// CREATE: adds a topic to the exam. New topics are never complete.
  ({String id, Future<void> write}) createTopic(
    String uid,
    String examId,
    TopicInput input,
  ) {
    final doc = _paths.topics(uid, examId).doc();
    final write = doc.set({
      ...input.toMap(),
      'examId': examId,
      'completionConfirmed': false,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return (id: doc.id, write: write);
  }

  /// UPDATE: changes only the editable fields of an existing topic.
  /// `update` (not `set`) fails if the topic was deleted meanwhile.
  ///
  /// `update` only touches the keys it is given, so when the student clears
  /// the confidence rating we must remove the old value explicitly.
  Future<void> updateTopic(
    String uid,
    String examId,
    String topicId,
    TopicInput input,
  ) {
    return _paths.topics(uid, examId).doc(topicId).update({
      ...input.toMap(),
      if (input.confidence == null) 'confidence': FieldValue.delete(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Marks a topic complete, or not, as the student chooses (PD-002).
  Future<void> setCompletion(
    String uid,
    String examId,
    String topicId,
    bool complete,
  ) {
    return _paths.topics(uid, examId).doc(topicId).update({
      'completionConfirmed': complete,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// DELETE: removes the topic document.
  Future<void> deleteTopic(String uid, String examId, String topicId) {
    return _paths.topics(uid, examId).doc(topicId).delete();
  }
}
