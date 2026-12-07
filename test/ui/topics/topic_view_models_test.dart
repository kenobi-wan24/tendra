import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tendra/data/repositories/auth_repository.dart';
import 'package:tendra/data/repositories/firestore_write.dart';
import 'package:tendra/data/repositories/topic_repository.dart';
import 'package:tendra/domain/models/topic.dart';
import 'package:tendra/ui/topics/view_models/topic_form_view_model.dart';
import 'package:tendra/ui/topics/view_models/topics_view_model.dart';

import '../../fakes/fake_repositories.dart';

/// ViewModel tests: no widgets, just commands and resulting state.
void main() {
  late FakeTopicRepository repository;
  late ProviderContainer container;

  setUp(() {
    repository = FakeTopicRepository();
    container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(
          FakeAuthRepository(user: testUser),
        ),
        topicRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);
  });

  const input = TopicInput(name: 'Genetics', estimatedMinutes: 90);

  group('TopicFormViewModel', () {
    test('save without a topic id creates a topic in that exam', () async {
      final sub = container.listen(topicFormViewModelProvider('e1'), (_, _) {});
      addTearDown(sub.close);

      final outcome = await container
          .read(topicFormViewModelProvider('e1').notifier)
          .save(input: input);

      expect(outcome, isNotNull);
      expect(repository.topics.single.examId, 'e1');
      expect(
        container.read(topicFormViewModelProvider('e1')).isSubmitting,
        isFalse,
      );
    });

    test('save with a topic id updates that topic', () async {
      final sub = container.listen(topicFormViewModelProvider('e1'), (_, _) {});
      addTearDown(sub.close);
      final created = await repository.createTopic('e1', input);

      await container
          .read(topicFormViewModelProvider('e1').notifier)
          .save(
            topicId: created.id,
            input: const TopicInput(name: 'Genetics', estimatedMinutes: 120),
          );

      expect(repository.topics, hasLength(1));
      expect(repository.topics.single.estimatedMinutes, 120);
    });

    test('a failed save returns null and exposes the message', () async {
      final sub = container.listen(topicFormViewModelProvider('e1'), (_, _) {});
      addTearDown(sub.close);
      repository.nextError = const DataException('Could not save this topic.');

      final outcome = await container
          .read(topicFormViewModelProvider('e1').notifier)
          .save(input: input);

      expect(outcome, isNull);
      expect(
        container.read(topicFormViewModelProvider('e1')).errorMessage,
        'Could not save this topic.',
      );
    });

    test('offline saves are reported as queued', () async {
      final sub = container.listen(topicFormViewModelProvider('e1'), (_, _) {});
      addTearDown(sub.close);
      repository.offline = true;

      final outcome = await container
          .read(topicFormViewModelProvider('e1').notifier)
          .save(input: input);

      expect(outcome!.queuedOffline, isTrue);
    });
  });

  group('TopicsViewModel', () {
    test('lists only the topics of its exam', () async {
      await repository.createTopic('e1', input);
      await repository.createTopic('e2', input);

      final sub = container.listen(topicsViewModelProvider('e1'), (_, _) {});
      addTearDown(sub.close);
      final topics = await container.read(topicsViewModelProvider('e1').future);

      expect(topics, hasLength(1));
      expect(topics.single.examId, 'e1');
    });

    test('deleteTopic removes it and returns a message', () async {
      await repository.createTopic('e1', input);
      final sub = container.listen(topicsViewModelProvider('e1'), (_, _) {});
      addTearDown(sub.close);
      final topic = (await container.read(topicsViewModelProvider('e1').future))
          .single;

      final result = await container
          .read(topicsViewModelProvider('e1').notifier)
          .deleteTopic(topic);

      expect(result.ok, isTrue);
      expect(result.message, '“Genetics” was deleted.');
      expect(repository.topics, isEmpty);
    });

    test('deleteTopic reports a failure without throwing', () async {
      await repository.createTopic('e1', input);
      final sub = container.listen(topicsViewModelProvider('e1'), (_, _) {});
      addTearDown(sub.close);
      final topic = (await container.read(topicsViewModelProvider('e1').future))
          .single;
      repository.nextError = const DataException(
        'Could not delete this topic.',
      );

      final result = await container
          .read(topicsViewModelProvider('e1').notifier)
          .deleteTopic(topic);

      expect(result.ok, isFalse);
      expect(repository.topics, hasLength(1));
    });
  });
}
