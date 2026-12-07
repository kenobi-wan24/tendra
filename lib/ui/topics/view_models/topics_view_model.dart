import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tendra/data/repositories/firestore_write.dart';
import 'package:tendra/data/repositories/topic_repository.dart';
import 'package:tendra/domain/models/topic.dart';

/// Result of a list command, for the View to show as a short message.
typedef CommandResult = ({bool ok, String message});

/// ViewModel for one exam's topic list (Figma S15).
///
/// READ: [build] listens to Firestore, so the list updates live after
/// every create, update or delete.
/// DELETE: [deleteTopic] (the View asks for confirmation first).
class TopicsViewModel extends StreamNotifier<List<Topic>> {
  TopicsViewModel(this.examId);

  final String examId;

  @override
  Stream<List<Topic>> build() =>
      ref.watch(topicRepositoryProvider).watchTopics(examId);

  Future<CommandResult> deleteTopic(Topic topic) async {
    try {
      final outcome = await ref
          .read(topicRepositoryProvider)
          .deleteTopic(examId, topic.id);
      return (
        ok: true,
        message: outcome.queuedOffline
            ? 'Deleted on this phone. It will sync when you\'re back online.'
            : '“${topic.name}” was deleted.',
      );
    } on DataException catch (e) {
      return (ok: false, message: e.message);
    }
  }
}

final topicsViewModelProvider = StreamNotifierProvider.autoDispose
    .family<TopicsViewModel, List<Topic>, String>(TopicsViewModel.new);
