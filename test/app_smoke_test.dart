import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tendra/app.dart';
import 'package:tendra/utils/clock.dart';

/// Foundation smoke tests: the app starts, tabs switch, and Create opens.
void main() {
  Future<void> pumpApp(WidgetTester tester) async {
    // A phone-sized screen, close to the Figma frames (402 x 874).
    tester.view.physicalSize = const Size(402 * 3, 874 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        // A fixed time keeps the greeting predictable.
        overrides: [
          clockProvider.overrideWithValue(() => DateTime(2026, 11, 24, 9)),
        ],
        child: const TendraApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('app opens on Home with greeting and empty state',
      (tester) async {
    await pumpApp(tester);

    expect(find.text('TENDRA'), findsOneWidget);
    expect(find.text('Good morning.'), findsOneWidget);
    expect(find.text('No exams yet'), findsOneWidget);
    expect(find.text('Create'), findsOneWidget);
  });

  testWidgets('bottom navigation switches between the four tabs',
      (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('Plan'));
    await tester.pumpAndSettle();
    expect(find.text('Your plan'), findsOneWidget);

    await tester.tap(find.text('Progress'));
    await tester.pumpAndSettle();
    expect(find.text('Your progress'), findsOneWidget);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Profile'), findsWidgets); // tab label + screen title

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.text('No exams yet'), findsOneWidget);
  });

  testWidgets('Create opens the quick-create sheet', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();

    expect(find.text('What would you like to add?'), findsOneWidget);
    expect(find.text('Add study topics'), findsOneWidget);
    expect(find.text('Generate study plan'), findsOneWidget);

    // Choosing an option closes the sheet and says it isn't built yet.
    await tester.tap(find.text('Add study topics'));
    await tester.pumpAndSettle();
    expect(find.text('What would you like to add?'), findsNothing);
    expect(find.textContaining('coming in a later build step'), findsOneWidget);
  });
}
