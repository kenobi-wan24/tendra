import 'dart:async';

import 'package:tendra/ui/core/themes/tendra_motion.dart';

/// Runs before every test file.
///
/// Pip's idle loop never ends, and the startup animation covers the first
/// screen, so both are switched off: tests then see the app at once and
/// `pumpAndSettle` can finish.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TendraMotion.loopsEnabled = false;
  TendraMotion.startupEnabled = false;
  await testMain();
}
