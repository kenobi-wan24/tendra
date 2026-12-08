import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';

/// Puts one widget on a phone-sized screen with the Tendra theme, for
/// testing a shared component on its own.
///
/// [textScale] imitates the phone's "font size" setting (1 is the default,
/// 2 is very large).
///
/// Pass `settle: false` for a widget that animates forever (a spinner),
/// because waiting for it to settle would never finish.
Future<void> pumpComponent(
  WidgetTester tester,
  Widget child, {
  double textScale = 1,
  Size screen = const Size(402, 874),
  bool settle = true,
}) async {
  tester.view.physicalSize = screen * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      theme: buildTendraTheme(),
      builder: (context, app) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: app!,
      ),
      home: child,
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}

/// Wraps a small component in a page with normal margins.
Widget onPage(Widget child) {
  return Scaffold(
    body: SafeArea(
      child: Padding(padding: const EdgeInsets.all(24), child: child),
    ),
  );
}
