import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tendra/ui/core/ui/pip_niche.dart';
import 'package:tendra/ui/dev/widgets/component_gallery_screen.dart';

import '../../fakes/fake_repositories.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/pump_component.dart';

/// The gallery puts every shared component on one page, so these tests also
/// check that the components lay out together without overflowing.
void main() {
  // Tall enough that the whole list is built, not just the first screen.
  const tallScreen = Size(402, 5000);

  testWidgets('every component lays out at the default text size', (
    tester,
  ) async {
    await pumpComponent(
      tester,
      const ComponentGalleryScreen(),
      screen: tallScreen,
    );

    expect(find.text('Session rows'), findsOneWidget);
    expect(find.text('Pip niche'), findsOneWidget);
    expect(find.byType(PipNiche), findsNWidgets(3));
    expect(tester.takeException(), isNull);
  });

  testWidgets('every component lays out at very large system text', (
    tester,
  ) async {
    await pumpComponent(
      tester,
      const ComponentGalleryScreen(),
      screen: const Size(402, 9000),
      textScale: 2,
    );

    expect(tester.takeException(), isNull);
  });

  testWidgets('every component lays out on a narrow phone', (tester) async {
    await pumpComponent(
      tester,
      const ComponentGalleryScreen(),
      screen: const Size(320, 6000),
    );

    expect(tester.takeException(), isNull);
  });

  testWidgets('Pip can be switched between poses', (tester) async {
    await pumpComponent(
      tester,
      const ComponentGalleryScreen(),
      screen: tallScreen,
    );

    await tester.tap(find.text('celebrating'));
    await tester.pumpAndSettle();

    final niches = tester.widgetList<PipNiche>(find.byType(PipNiche));
    expect(niches.every((niche) => niche.pose == PipPose.celebrating), isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Profile links to the gallery in debug builds', (tester) async {
    await pumpTendraApp(tester, auth: FakeAuthRepository(user: testUser));

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Component gallery (debug)'));
    await tester.pumpAndSettle();

    expect(find.text('Component gallery'), findsOneWidget);
  });
}
