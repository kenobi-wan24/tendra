import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tendra/data/repositories/firestore_write.dart';
import 'package:tendra/domain/models/topic.dart';
import 'package:tendra/ui/core/ui/form_widgets.dart';

import '../../fakes/fake_repositories.dart';
import '../../helpers/pump_app.dart';

/// End-to-end UI tests of Study Topic Management (Create, Read, Update,
/// Delete) using in-memory repositories in place of Firestore.
void main() {
  late FakeTopicRepository topics;

  Future<void> openBiologyTopics(WidgetTester tester) async {
    await pumpTendraApp(
      tester,
      auth: FakeAuthRepository(user: testUser),
      exams: FakeExamRepository([biologyExam]),
      topics: topics,
    );
    // Home's "Next exam" section opens the exam's topics.
    await tapVisible(tester, find.text('Biology Unit Test'));
  }

  /// The text field under the label [label].
  Finder field(String label) => find.descendant(
    of: find.widgetWithText(LabeledField, label),
    matching: find.byType(TextFormField),
  );

  Future<void> tapButton(WidgetTester tester, String label) async {
    await tester.ensureVisible(find.text(label));
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  setUp(() => topics = FakeTopicRepository());

  testWidgets('READ: empty state, then topics of the selected exam', (
    tester,
  ) async {
    await openBiologyTopics(tester);

    expect(find.text('Biology topics'), findsOneWidget);
    expect(find.text('BIOLOGY UNIT TEST'), findsOneWidget);
    expect(find.text('No topics yet'), findsOneWidget);

    // A topic saved elsewhere appears live (Firestore stream behaviour).
    await topics.createTopic(
      biologyExam.id,
      const TopicInput(name: 'Genetics', estimatedMinutes: 90),
    );
    await tester.pumpAndSettle();
    expect(find.text('Genetics'), findsOneWidget);
    // Saved without a rating: shown as "Not rated", never as Medium.
    expect(find.text('Not rated · 90 min'), findsOneWidget);
    expect(find.text('1 TOPIC · 90 MIN ESTIMATED'), findsOneWidget);
  });

  testWidgets('CREATE: validation, then save to the parent exam', (
    tester,
  ) async {
    await openBiologyTopics(tester);
    await tapButton(tester, 'Add topic');

    expect(find.text('Topic details'), findsOneWidget);
    expect(find.text('BIOLOGY'), findsOneWidget); // subject from the exam

    // Empty form: nothing is saved.
    await tapButton(tester, 'Save topic');
    expect(find.text('Enter a topic name.'), findsOneWidget);
    expect(find.text('Enter the estimated study time.'), findsOneWidget);
    expect(topics.topics, isEmpty);

    await tester.enterText(field('Topic name'), 'Cell Division');
    await tester.enterText(
      field('What needs attention?'),
      'Mitosis, meiosis, and chromosome behavior',
    );
    await tester.tap(find.text('High'));
    await tester.enterText(field('Estimated study time'), '150');
    await tapButton(tester, 'Save topic');

    // Back on the list, which shows the new topic.
    expect(find.text('Biology topics'), findsOneWidget);
    expect(find.text('Cell Division'), findsOneWidget);
    expect(find.text('High confidence · 150 min'), findsOneWidget);
    expect(find.text('Topic saved.'), findsOneWidget);

    final saved = topics.topics.single;
    expect(saved.examId, biologyExam.id);
    expect(saved.confidence, TopicConfidence.high);
    expect(saved.estimatedMinutes, 150);
    expect(saved.note, 'Mitosis, meiosis, and chromosome behavior');
  });

  testWidgets('CREATE: no confidence is pre-selected; saving unrated works', (
    tester,
  ) async {
    await openBiologyTopics(tester);
    await tapButton(tester, 'Add topic');

    expect(find.text('Not rated. Rate it whenever you like.'), findsOneWidget);

    await tester.enterText(field('Topic name'), 'Genetics');
    await tester.enterText(field('Estimated study time'), '90');
    await tapButton(tester, 'Save topic');

    expect(find.text('Not rated · 90 min'), findsOneWidget);
    expect(topics.topics.single.confidence, isNull);
  });

  testWidgets('CREATE: a failed save keeps the form open with a message', (
    tester,
  ) async {
    await openBiologyTopics(tester);
    await tapButton(tester, 'Add topic');

    topics.nextError = const DataException(
      'Could not save this topic. Try again.',
    );
    await tester.enterText(field('Topic name'), 'Genetics');
    await tester.enterText(field('Estimated study time'), '60');
    await tapButton(tester, 'Save topic');

    expect(find.text('Topic details'), findsOneWidget);
    expect(find.text('Could not save this topic. Try again.'), findsOneWidget);
    expect(topics.topics, isEmpty);
  });

  testWidgets('UPDATE: the form is pre-filled and saves changes', (
    tester,
  ) async {
    topics = FakeTopicRepository([
      Topic(
        id: 't1',
        examId: biologyExam.id,
        name: 'Cell Division',
        note: 'Mitosis',
        confidence: TopicConfidence.low,
        estimatedMinutes: 150,
      ),
    ]);
    await openBiologyTopics(tester);

    await tester.tap(find.byTooltip('Edit Cell Division'));
    await tester.pumpAndSettle();

    // Existing values are shown.
    String textOf(String label) =>
        tester.widget<TextFormField>(field(label)).controller!.text;
    expect(textOf('Topic name'), 'Cell Division');
    expect(textOf('What needs attention?'), 'Mitosis');
    expect(textOf('Estimated study time'), '150');

    await tester.enterText(field('Estimated study time'), '0');
    await tapButton(tester, 'Save changes');
    expect(
      find.text('Estimated time must be more than 0 minutes.'),
      findsOneWidget,
    );

    await tester.enterText(field('Estimated study time'), '180');
    await tester.tap(find.text('Medium'));
    await tapButton(tester, 'Save changes');

    expect(find.text('Medium confidence · 180 min'), findsOneWidget);
    expect(find.text('Topic updated.'), findsOneWidget);
    final updated = topics.topics.single;
    expect(updated.id, 't1'); // same document, not a new one
    expect(updated.estimatedMinutes, 180);
    expect(updated.confidence, TopicConfidence.medium);
  });

  testWidgets('UPDATE: tapping the chosen rating again clears it', (
    tester,
  ) async {
    topics = FakeTopicRepository([
      Topic(
        id: 't1',
        examId: biologyExam.id,
        name: 'Cell Division',
        confidence: TopicConfidence.high,
        estimatedMinutes: 150,
      ),
    ]);
    await openBiologyTopics(tester);
    expect(find.text('High confidence · 150 min'), findsOneWidget);

    await tester.tap(find.byTooltip('Edit Cell Division'));
    await tester.pumpAndSettle();
    expect(find.text('Tap High again to clear your rating.'), findsOneWidget);

    await tester.tap(find.text('High'));
    await tester.pump();
    expect(find.text('Not rated. Rate it whenever you like.'), findsOneWidget);

    await tapButton(tester, 'Save changes');
    expect(find.text('Not rated · 150 min'), findsOneWidget);
    expect(topics.topics.single.confidence, isNull);
  });

  testWidgets('DELETE: asks first; Cancel keeps the topic, Delete removes it', (
    tester,
  ) async {
    topics = FakeTopicRepository([
      Topic(
        id: 't1',
        examId: biologyExam.id,
        name: 'Genetics',
        estimatedMinutes: 90,
      ),
    ]);
    await openBiologyTopics(tester);

    await tester.tap(find.byTooltip('Delete Genetics'));
    await tester.pumpAndSettle();
    expect(find.text('Delete this topic?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(topics.topics, hasLength(1));
    expect(find.text('Genetics'), findsOneWidget);

    await tester.tap(find.byTooltip('Delete Genetics'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(topics.topics, isEmpty);
    expect(find.text('No topics yet'), findsOneWidget);
    expect(find.text('“Genetics” was deleted.'), findsOneWidget);
  });

  testWidgets('DELETE: a failure is reported and the topic stays', (
    tester,
  ) async {
    topics = FakeTopicRepository([
      Topic(
        id: 't1',
        examId: biologyExam.id,
        name: 'Genetics',
        estimatedMinutes: 90,
      ),
    ]);
    await openBiologyTopics(tester);

    topics.nextError = const DataException(
      'Could not delete this topic. Try again.',
    );
    await tester.tap(find.byTooltip('Delete Genetics'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(
      find.text('Could not delete this topic. Try again.'),
      findsOneWidget,
    );
    expect(find.text('Genetics'), findsOneWidget);
  });
}
