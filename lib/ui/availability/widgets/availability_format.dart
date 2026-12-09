import 'package:intl/intl.dart';

import 'package:tendra/domain/models/availability.dart';

/// "4:00 PM" for minutes after midnight (960). 1440 (midnight at the end of
/// the day) reads "12:00 AM".
///
/// An explicit pattern, not `DateFormat.jm()`: newer locale data puts a
/// narrow no-break space before AM/PM, which reads the same but makes text
/// differ between devices and tests.
String formatClock(int minutes) =>
    DateFormat('h:mm a')
        .format(DateTime(2024, 1, 1).add(Duration(minutes: minutes)));

/// "4:00 PM–6:00 PM".
String formatWindow(TimeWindow window) =>
    '${formatClock(window.start)}–${formatClock(window.end)}';

/// "4:00 PM–6:00 PM and 8:00 PM–9:30 PM", or null when there are none.
String? formatWindows(List<TimeWindow> windows) {
  if (windows.isEmpty) return null;
  final parts = [for (final window in windows) formatWindow(window)];
  if (parts.length == 1) return parts.single;
  return '${parts.sublist(0, parts.length - 1).join(', ')} and ${parts.last}';
}

/// "Friday, 18 December".
String formatLongDate(DateTime date) => DateFormat('EEEE, d MMMM').format(date);
