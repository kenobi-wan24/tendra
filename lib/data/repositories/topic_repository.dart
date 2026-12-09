import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tendra/data/repositories/auth_repository.dart';
import 'package:tendra/data/repositories/firestore_write.dart';
import 'package:tendra/data/services/topic_firestore_service.dart';
import 'package:tendra/domain/models/topic.dart';

/// Single source of truth for study topics (the CRUD feature).
///
/// ViewModels call these four operations; they never touch Firestore.
abstract class TopicRepository {
  /// READ: the exam's topics, updated live.
  Stream<List<Topic>> watchTopics(String examId);

  /// CREATE. Throws [DataException] on failure.
  Future<WriteOutcome> createTopic(String examId, TopicInput input);

  /// UPDATE. Throws [DataException] on failure.
  Future<WriteOutcome> updateTopic(
    String examId,
    String topicId,
    TopicInput input,
  );

  /// DELETE. Throws [DataException] on failure.
  Future<WriteOutcome> deleteTopic(String examId, String topicId);

  /// Marks the topic complete (or not). Only the student does this, never
  /// the app (PD-002). Throws [DataException] on failure.
  Future<WriteOutcome> setCompletion(
    String examId,
    String topicId, {
    required bool complete,
  });
}

class FirestoreTopicRepository implements TopicRepository {
  FirestoreTopicRepository(this._auth, this._service);

  final AuthRepository _auth;
  final TopicFirestoreService _service;

  String get _uid {
    final user = _auth.currentUser;
    if (user == null) {
      throw const DataException('You are signed out. Sign in again.');
    }
    return user.uid;
  }

  @override
  Stream<List<Topic>> watchTopics(String examId) =>
      mapFirestoreReadErrors(_service.watchTopics(_uid, examId), 'topics');

  @override
  Future<WriteOutcome> createTopic(String examId, TopicInput input) {
    final created = _service.createTopic(_uid, examId, input);
    return awaitFirestoreWrite(
      created.id,
      created.write,
      failureMessage: 'Could not save this topic.',
    );
  }

  @override
  Future<WriteOutcome> updateTopic(
    String examId,
    String topicId,
    TopicInput input,
  ) {
    return awaitFirestoreWrite(
      topicId,
      _service.updateTopic(_uid, examId, topicId, input),
      failureMessage: 'Could not update this topic.',
    );
  }

  @override
  Future<WriteOutcome> setCompletion(
    String examId,
    String topicId, {
    required bool complete,
  }) {
    return awaitFirestoreWrite(
      topicId,
      _service.setCompletion(_uid, examId, topicId, complete),
      failureMessage: 'Could not update this topic.',
    );
  }

  @override
  Future<WriteOutcome> deleteTopic(String examId, String topicId) {
    return awaitFirestoreWrite(
      topicId,
      _service.deleteTopic(_uid, examId, topicId),
      failureMessage: 'Could not delete this topic.',
    );
  }
}

final topicRepositoryProvider = Provider<TopicRepository>((ref) {
  return FirestoreTopicRepository(
    ref.watch(authRepositoryProvider),
    TopicFirestoreService(),
  );
});
