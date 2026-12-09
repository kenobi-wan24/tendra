import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes/fake_repositories.dart';
import 'helpers/pump_app.dart';

/// Smoke tests: sign-in guard, tabs, and the Create sheet.
void main() {
  testWidgets('a signed-out student sees Welcome', (tester) async {
    await pumpTendraApp(tester, auth: FakeAuthRepository());

    expect(find.text('Grow at your\nown pace.'), findsOneWidget);
    expect(find.text('Get started'), findsOneWidget);
    expect(find.text('I already have an account'), findsOneWidget);
    expect(find.text('Home'), findsNothing); // no bottom navigation
  });

  testWidgets('signing in opens Home with the student\'s name', (tester) async {
    final auth = FakeAuthRepository();
    await pumpTendraApp(tester, auth: auth);

    await tester.tap(find.text('I already have an account'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);

    // Validation runs before anything is sent.
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Enter your email address.'), findsOneWidget);
    expect(find.text('Enter your password.'), findsOneWidget);

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'maya@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'secret123');
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('Good morning.'), findsOneWidget);
    expect(find.text('No exams yet'), findsOneWidget);
  });

  testWidgets('signed-in Home greets by first name and shows the next exam', (
    tester,
  ) async {
    await pumpTendraApp(
      tester,
      auth: FakeAuthRepository(user: testUser),
      exams: FakeExamRepository([biologyExam]),
    );

    expect(find.text('TENDRA'), findsOneWidget);
    expect(find.text('Good morning, Maya.'), findsOneWidget);
    expect(find.text('NEXT EXAM'), findsOneWidget);
    expect(find.text('Biology Unit Test'), findsOneWidget);
    expect(find.text('8'), findsOneWidget);
    expect(find.text('days to go'), findsOneWidget);
    expect(find.text('Saturday, 12 December'), findsOneWidget);
  });

  testWidgets('bottom navigation switches between the four tabs', (
    tester,
  ) async {
    await pumpTendraApp(tester, auth: FakeAuthRepository(user: testUser));

    await tester.tap(find.text('Plan'));
    await tester.pumpAndSettle();
    expect(find.text('No study plan yet'), findsOneWidget);
    expect(find.text('Your exams'), findsOneWidget);

    await tester.tap(find.text('Progress'));
    await tester.pumpAndSettle();
    expect(find.text('Overview'), findsOneWidget);
    expect(find.text('History'), findsOneWidget);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Maya Chen'), findsOneWidget);
    expect(find.text('Sign out'), findsOneWidget);

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.text('No exams yet'), findsOneWidget);
  });

  testWidgets('signing out returns to Welcome', (tester) async {
    await pumpTendraApp(tester, auth: FakeAuthRepository(user: testUser));

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();

    expect(find.text('Get started'), findsOneWidget);
    expect(find.text('I already have an account'), findsOneWidget);
  });

  testWidgets('Create opens the quick-create sheet', (tester) async {
    await pumpTendraApp(tester, auth: FakeAuthRepository(user: testUser));

    // Quick Create is the square "+" in the centre of the nav bar.
    await tester.tap(find.byTooltip('Create'));
    await tester.pumpAndSettle();

    expect(find.text('What would you like to add?'), findsOneWidget);
    expect(find.text('Add study topics'), findsOneWidget);
    expect(find.text('Generate study plan'), findsOneWidget);

    // "Add an exam" opens the exam form.
    // (Home shows its own "Add an exam" button behind the sheet.)
    await tester.tap(find.text('Add an exam').last);
    await tester.pumpAndSettle();
    expect(find.text('Exam details'), findsOneWidget);
    expect(find.text('Save exam'), findsOneWidget);
  });
}
