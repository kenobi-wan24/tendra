import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tendra/ui/core/themes/tendra_tokens.dart';
import 'package:tendra/ui/core/ui/tendra_button.dart';
import 'package:tendra/ui/core/ui/tendra_icon.dart';
import 'package:tendra/ui/shell/widgets/tendra_bottom_nav.dart';

import '../../helpers/pump_component.dart';

void main() {
  group('buttons', () {
    testWidgets('each style reports a tap', (tester) async {
      final taps = <String>[];
      await pumpComponent(
        tester,
        onPage(
          Column(
            children: [
              TendraPrimaryButton(
                label: 'Save exam',
                onPressed: () => taps.add('primary'),
              ),
              TendraSecondaryButton(
                label: 'Sign out',
                onPressed: () => taps.add('secondary'),
              ),
              TendraQuietButton(
                label: 'Not now',
                onPressed: () => taps.add('quiet'),
              ),
            ],
          ),
        ),
      );

      await tester.tap(find.text('Save exam'));
      await tester.tap(find.text('Sign out'));
      await tester.tap(find.text('Not now'));
      expect(taps, ['primary', 'secondary', 'quiet']);
    });

    testWidgets('are at least as tall as the Figma heights', (tester) async {
      await pumpComponent(
        tester,
        onPage(
          Column(
            children: [
              TendraPrimaryButton(label: 'Primary', onPressed: () {}),
              TendraSecondaryButton(label: 'Secondary', onPressed: () {}),
              TendraQuietButton(label: 'Quiet', onPressed: () {}),
            ],
          ),
        ),
      );

      expect(
        tester.getSize(find.byType(FilledButton)).height,
        TendraSize.buttonHeight,
      );
      expect(
        tester.getSize(find.byType(OutlinedButton)).height,
        TendraSize.buttonHeight,
      );
      expect(
        tester.getSize(find.byType(TextButton)).height,
        greaterThanOrEqualTo(TendraSize.minTouch),
      );
    });

    testWidgets('a saving primary button cannot be tapped twice', (
      tester,
    ) async {
      var taps = 0;
      await pumpComponent(
        tester,
        onPage(
          TendraPrimaryButton(
            label: 'Save exam',
            isLoading: true,
            onPressed: () => taps++,
          ),
        ),
        // The spinner never stops, so don't wait for it to settle.
        settle: false,
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Save exam'), findsNothing);
      await tester.tap(find.byType(FilledButton), warnIfMissed: false);
      expect(taps, 0);
    });

    testWidgets('a loading label keeps words beside the spinner', (
      tester,
    ) async {
      await pumpComponent(
        tester,
        onPage(
          TendraPrimaryButton(
            label: 'Sign in',
            loadingLabel: 'Signing in',
            isLoading: true,
            onPressed: () {},
          ),
        ),
        settle: false,
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Signing in'), findsOneWidget);
      expect(find.text('Sign in'), findsNothing);
    });

    testWidgets('expand: false makes the button only as wide as its label', (
      tester,
    ) async {
      await pumpComponent(
        tester,
        onPage(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TendraPrimaryButton(label: 'Wide', onPressed: () {}),
              TendraPrimaryButton(
                label: 'Narrow',
                expand: false,
                onPressed: () {},
              ),
            ],
          ),
        ),
      );

      final wide = tester.getSize(find.byType(FilledButton).at(0));
      final narrow = tester.getSize(find.byType(FilledButton).at(1));
      expect(wide.width, 402 - 48); // the page minus its margins
      expect(narrow.width, lessThan(160));
    });
  });

  group('bottom navigation', () {
    const items = [
      TendraNavItem(label: 'Home', iconAsset: TendraIcons.home),
      TendraNavItem(label: 'Plan', iconAsset: TendraIcons.calendar),
      TendraNavItem(label: 'Progress', iconAsset: TendraIcons.leaf),
      TendraNavItem(label: 'Profile', iconAsset: TendraIcons.user),
    ];

    Future<void> pumpNav(
      WidgetTester tester, {
      int currentIndex = 0,
      ValueChanged<int>? onTabSelected,
      VoidCallback? onCreate,
      double textScale = 1,
    }) {
      return pumpComponent(
        tester,
        Scaffold(
          bottomNavigationBar: TendraBottomNav(
            items: items,
            currentIndex: currentIndex,
            onTabSelected: onTabSelected ?? (_) {},
            onCreate: onCreate ?? () {},
          ),
        ),
        textScale: textScale,
      );
    }

    testWidgets('tapping a tab reports its position', (tester) async {
      final selected = <int>[];
      await pumpNav(tester, onTabSelected: selected.add);

      await tester.tap(find.text('Plan'));
      await tester.tap(find.text('Progress'));
      await tester.tap(find.text('Profile'));
      await tester.tap(find.text('Home'));
      expect(selected, [1, 2, 3, 0]);
    });

    testWidgets('Quick Create is separate from the tabs', (tester) async {
      final selected = <int>[];
      var created = 0;
      await pumpNav(
        tester,
        onTabSelected: selected.add,
        onCreate: () => created++,
      );

      await tester.tap(find.byTooltip('Create'));
      expect(created, 1);
      expect(selected, isEmpty);

      // It sits in the centre, between Plan and Progress.
      final create = tester.getRect(find.byTooltip('Create'));
      expect(create.left, greaterThan(tester.getRect(find.text('Plan')).right));
      expect(
        create.right,
        lessThan(tester.getRect(find.text('Progress')).left),
      );
      expect(create.size, const Size(56, 56));
    });

    testWidgets('marks the active tab for screen readers', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpNav(tester, currentIndex: 2);

      expect(
        tester.getSemantics(find.bySemanticsLabel('Progress')),
        isSemantics(isSelected: true, isButton: true),
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('Home')),
        isSemantics(isSelected: false, isButton: true),
      );
      handle.dispose();
    });

    testWidgets('is 84 high and keeps its labels inside at large text', (
      tester,
    ) async {
      await pumpNav(tester, textScale: 2);

      expect(tester.getSize(find.byType(TendraBottomNav)).height, 84);
      expect(tester.takeException(), isNull);
    });
  });
}
