import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Returns the current date and time.
///
/// ViewModels and the scheduling engine read "now" through this provider
/// instead of calling `DateTime.now()` directly. Tests override it with a
/// fixed time, so date-based logic (greetings, missed sessions, exam
/// deadlines) can be tested reliably.
typedef Clock = DateTime Function();

final clockProvider = Provider<Clock>((ref) => DateTime.now);
