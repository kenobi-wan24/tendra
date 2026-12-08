import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tendra/domain/models/topic.dart';
import 'package:tendra/ui/core/ui/exam_tree.dart';

import '../../fakes/fake_repositories.dart';
import '../../helpers/pump_app.dart';

/// Home (HOME-02): before a study plan exists it recommends one next step,
/// shows the next exam as a tree, and leaves the week empty.
void main() {
  Topic topic(String id, int minutes) => Topic(
    id: id,
    examId: biologyExam.id,
    name: id,
    estimatedMinutes: minutes,
  );

  testWidgets('with no exam, Home asks for one', (tester) async {
    await pumpTendraApp(tester, auth: FakeAuthRepository(user: testUser));

    expect(find.text('Good morning, Maya.'), findsOneWidget);
    expect(find.text('YOUR NEXT STEP'), findsOneWidget);
    expect(find.text('No exams yet'), findsOneWidget);
    expect(find.text('Not added yet.'), findsNWidgets(2));
    expect(find.text('NEXT EXAM'), findsNothing);

    await tester.ensureVisible(find.text('Add an exam'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add an exam'));
    await tester.pumpAndSettle();
    expect(find.text('Exam details'), findsOneWidget);
  });

  testWidgets('with an exam but no topics, Home asks for topics', (
    tester,
  ) async {
    await pumpTendraApp(
      tester,
      auth: FakeAuthRepository(user: testUser),
      exams: FakeExamRepository([biologyExam]),
    );

    expect(find.text('Add topics for Biology Unit Test'), findsOneWidget);
    expect(find.text('Add topics'), findsOneWidget);
    expect(
      find.text('No branches yet. Each topic you add grows one.'),
      findsOneWidget,
    );
  });

  testWidgets('with topics, Home shows the tree and honest progress', (
    tester,
  ) async {
    await pumpTendraApp(
      tester,
      auth: FakeAuthRepository(user: testUser),
      exams: FakeExamRepository([biologyExam]),
      topics: FakeTopicRepository([
        topic('Cells', 90),
        topic('Genetics', 120),
        topic('Ecology', 60),
      ]),
    );

    expect(find.text('Tell Tendra when you can study'), findsOneWidget);
    expect(find.text('3 topics, 4 h 30 min to study.'), findsOneWidget);
    expect(find.text('0% of planned study time done'), findsOneWidget);
    expect(
      find.text('3 topic branches. Every 30 focused minutes grows a leaf.'),
      findsOneWidget,
    );

    final tree = tester.widget<ExamTree>(find.byType(ExamTree));
    expect(tree.topicCount, 3);
    expect(tree.leaves, 0); // no sessions yet, so no leaves
  });

  testWidgets('the week is empty until a plan exists', (tester) async {
    await pumpTendraApp(tester, auth: FakeAuthRepository(user: testUser));

    await tester.ensureVisible(find.text('Your week'));
    await tester.pumpAndSettle();
    expect(
      find.text('Your week fills in once you generate a study plan.'),
      findsOneWidget,
    );
  });

  testWidgets('Home lays out at very large system text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await pumpTendraApp(
      tester,
      auth: FakeAuthRepository(user: testUser),
      exams: FakeExamRepository([biologyExam]),
      topics: FakeTopicRepository([topic('Cells', 90)]),
    );

    expect(tester.takeException(), isNull);
  });
}
