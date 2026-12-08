import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tendra/ui/core/ui/form_widgets.dart';

import '../../fakes/fake_repositories.dart';
import '../../helpers/pump_app.dart';

/// Minimal exam flow: list (S12) and create (S14), the prerequisite for
/// topics.
void main() {
  Finder field(String label) => find.descendant(
    of: find.widgetWithText(LabeledField, label),
    matching: find.byType(TextFormField),
  );

  testWidgets('"Your exams" on the Plan tab lists exams with days left', (
    tester,
  ) async {
    await pumpTendraApp(
      tester,
      auth: FakeAuthRepository(user: testUser),
      exams: FakeExamRepository([biologyExam]),
    );
    await tester.tap(find.text('Plan'));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Your exams'));

    expect(find.text('Exams'), findsOneWidget);
    expect(find.text('BIOLOGY · 8 DAYS'), findsOneWidget);
    expect(find.text('Biology Unit Test'), findsOneWidget);
    expect(find.text('Dec 12, 2026 · 0 topics'), findsOneWidget);
    expect(find.text('Add another exam'), findsOneWidget);
  });

  testWidgets('creating an exam validates, saves and opens its topics', (
    tester,
  ) async {
    final exams = FakeExamRepository();
    await pumpTendraApp(
      tester,
      auth: FakeAuthRepository(user: testUser),
      exams: exams,
    );

    await tester.tap(find.text('Add an exam'));
    await tester.pumpAndSettle();
    expect(find.text('Exam details'), findsOneWidget);

    await tester.ensureVisible(find.text('Save exam'));
    await tester.tap(find.text('Save exam'));
    await tester.pumpAndSettle();
    expect(find.text('Enter the exam name.'), findsOneWidget);
    expect(find.text('Choose the exam date.'), findsOneWidget);
    expect(exams.exams, isEmpty);

    await tester.enterText(field('Exam name'), 'Chemistry Midterm');
    await tester.enterText(field('Subject'), 'Chemistry');
    await tester.tap(field('Date'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('15')); // 15 Dec 2026 in the date picker
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Save exam'));
    await tester.tap(find.text('Save exam'));
    await tester.pumpAndSettle();

    final saved = exams.exams.single;
    expect(saved.title, 'Chemistry Midterm');
    expect(saved.examDate, DateTime(2026, 12, 15));
    // The next step, adding topics, opens straight away.
    expect(find.text('Chemistry topics'), findsOneWidget);
    expect(find.text('No topics yet'), findsOneWidget);
  });
}
