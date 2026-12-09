import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../fakes/fake_repositories.dart';
import '../../helpers/pump_app.dart';

/// Profile as the hub (owner decision, 10 Dec 2026): exams and topics,
/// study times and the guide are one tap away.
void main() {
  Future<void> openProfile(WidgetTester tester) async {
    await pumpTendraApp(tester, auth: FakeAuthRepository(user: testUser));
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
  }

  testWidgets('Exams and topics opens the exam list, and back returns', (
    tester,
  ) async {
    await openProfile(tester);

    await tapVisible(tester, find.text('Exams and topics'));
    // The exam list: its header and its "Add exam" button.
    expect(find.text('Exams'), findsOneWidget);
    expect(find.byTooltip('Add exam'), findsOneWidget);

    Navigator.of(tester.element(find.text('Exams'))).pop();
    await tester.pumpAndSettle();
    expect(find.text('Exams and topics'), findsOneWidget);
  });

  testWidgets('How to read your progress opens the guide', (tester) async {
    await openProfile(tester);

    await tapVisible(tester, find.text('How to read your progress'));
    expect(find.text('Leaf'), findsOneWidget);
  });

  testWidgets('Home has no notification bell any more', (tester) async {
    await pumpTendraApp(tester, auth: FakeAuthRepository(user: testUser));
    expect(find.byTooltip('Notifications'), findsNothing);
  });
}
