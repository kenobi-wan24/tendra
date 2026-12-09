import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../fakes/fake_repositories.dart';
import '../../helpers/pump_app.dart';

/// Welcome (AUTH-01) and the three onboarding pages (AUTH-02a, b, c).
void main() {
  Future<void> openOnboarding(WidgetTester tester) async {
    await pumpTendraApp(tester, auth: FakeAuthRepository());
    await tapVisible(tester, find.text('Get started'));
  }

  testWidgets('Welcome says what Tendra does and offers both ways in', (
    tester,
  ) async {
    await pumpTendraApp(tester, auth: FakeAuthRepository());

    expect(find.text('Tendra'), findsOneWidget);
    expect(find.text('Grow at your\nown pace.'), findsOneWidget);
    expect(find.text('ADAPTIVE STUDY PLANNING'), findsOneWidget);
    expect(
      find.text(
        'Tendra shapes your study plan around your time, your exams, and '
        'the way you learn.',
      ),
      findsOneWidget,
    );
    expect(find.text('Get started'), findsOneWidget);
    expect(find.text('I already have an account'), findsOneWidget);
  });

  testWidgets('"Get started" walks through three pages, then Sign up', (
    tester,
  ) async {
    await openOnboarding(tester);

    expect(find.text('Step 1 of 3'), findsOneWidget);
    expect(find.text('Every exam grows its own tree'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Step 2 of 3'), findsOneWidget);
    expect(find.text('Plan around the time you have'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Step 3 of 3'), findsOneWidget);
    expect(
      find.text('Missed a session? Your plan can grow around it'),
      findsOneWidget,
    );

    // On the last page the main button changes from "Next".
    expect(find.text('Next'), findsNothing);
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();
    expect(find.text('Create your account'), findsOneWidget);
  });

  testWidgets('pages can be swiped', (tester) async {
    await openOnboarding(tester);

    await tester.drag(find.byType(PageView), const Offset(-400, 0));
    await tester.pumpAndSettle();
    expect(find.text('Step 2 of 3'), findsOneWidget);

    await tester.drag(find.byType(PageView), const Offset(400, 0));
    await tester.pumpAndSettle();
    expect(find.text('Step 1 of 3'), findsOneWidget);
  });

  testWidgets('"Skip" opens Sign up, and Back there returns to Welcome', (
    tester,
  ) async {
    await openOnboarding(tester);

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(find.text('Create your account'), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Grow at your\nown pace.'), findsOneWidget);
    expect(find.text('Step 3 of 3'), findsNothing);
  });

  testWidgets('the phone\'s Back button goes to the previous page', (
    tester,
  ) async {
    await openOnboarding(tester);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Step 2 of 3'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Step 1 of 3'), findsOneWidget);

    // On the first page, Back leaves onboarding.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Grow at your\nown pace.'), findsOneWidget);
  });
}
