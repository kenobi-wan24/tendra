import 'package:tendra/domain/models/date_key.dart';

/// Availability (DEC-001 PD-008 and M15).
///
/// - Each of the seven days may have several study time windows.
/// - A day's available minutes are CALCULATED from its windows. There is no
///   separate daily cap (M15).
/// - A date exception replaces one specific date's windows: either a day
///   off (no windows) or different hours.
///
/// Pure Dart: no Flutter or Firebase imports, so the scheduling engine can
/// use these types directly.

/// One study time window inside a day, e.g. 4:00 PM to 6:00 PM.
///
/// Times are minutes after midnight, so 16:00 is 960. A window never runs
/// past midnight.
class TimeWindow implements Comparable<TimeWindow> {
  const TimeWindow(this.start, this.end);

  /// Builds a window from hours and minutes, e.g. `TimeWindow.hm(16, 0,
  /// 18, 0)`.
  const TimeWindow.hm(
    int startHour,
    int startMinute,
    int endHour,
    int endMinute,
  ) : start = startHour * 60 + startMinute,
      end = endHour * 60 + endMinute;

  /// Minutes after midnight when the window starts (0–1439).
  final int start;

  /// Minutes after midnight when the window ends (1–1440, after [start]).
  final int end;

  /// Length of the window in minutes.
  int get minutes => end - start;

  /// True when this window and [other] share any minute. Windows that only
  /// touch (one ends at 6:00, the next starts at 6:00) do not overlap.
  bool overlaps(TimeWindow other) => start < other.end && other.start < end;

  /// Stored form, e.g. "16:00-18:00".
  String toStorage() => '${_hhmm(start)}-${_hhmm(end)}';

  /// Reads the stored form. Returns null when the text is not a valid
  /// window, so broken data is skipped instead of crashing the app.
  static TimeWindow? tryParse(Object? text) {
    if (text is! String) return null;
    final match = RegExp(r'^(\d{2}):(\d{2})-(\d{2}):(\d{2})$').firstMatch(text);
    if (match == null) return null;
    final values = [for (var i = 1; i <= 4; i++) int.parse(match.group(i)!)];
    final start = values[0] * 60 + values[1];
    final end = values[2] * 60 + values[3];
    if (values[1] > 59 || values[3] > 59) return null;
    if (start < 0 || end > 24 * 60 || end <= start) return null;
    return TimeWindow(start, end);
  }

  static String _hhmm(int minutes) {
    final h = (minutes ~/ 60).toString().padLeft(2, '0');
    final m = (minutes % 60).toString().padLeft(2, '0');
    return '$h:$m';
  }

  @override
  int compareTo(TimeWindow other) => start.compareTo(other.start);

  @override
  bool operator ==(Object other) =>
      other is TimeWindow && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);

  @override
  String toString() => 'TimeWindow(${toStorage()})';
}

/// The student's usual week: the windows for each weekday.
///
/// Weekdays use Dart's numbering: [DateTime.monday] (1) to
/// [DateTime.sunday] (7).
class WeeklyAvailability {
  WeeklyAvailability([Map<int, List<TimeWindow>> days = const {}])
    : days = {
        for (
          var weekday = DateTime.monday;
          weekday <= DateTime.sunday;
          weekday++
        )
          weekday: List.unmodifiable([...?days[weekday]]..sort()),
      };

  /// Nothing set yet: every day has no windows.
  static final empty = WeeklyAvailability();

  /// Weekday → its windows, earliest first. Always has all seven days.
  final Map<int, List<TimeWindow>> days;

  /// The day's windows, earliest first.
  List<TimeWindow> windowsOn(int weekday) => days[weekday] ?? const [];

  /// Calculated available minutes for the weekday (M15).
  int minutesOn(int weekday) =>
      windowsOn(weekday).fold(0, (sum, window) => sum + window.minutes);

  /// Calculated available minutes in a usual week.
  int get weeklyMinutes => [
    for (var weekday = DateTime.monday; weekday <= DateTime.sunday; weekday++)
      minutesOn(weekday),
  ].fold(0, (sum, minutes) => sum + minutes);

  /// How many days of the week have at least one window.
  int get studyDays => days.values.where((list) => list.isNotEmpty).length;

  /// True once at least one day has a window (UC5 precondition 4, as
  /// refined by M15).
  bool get hasAnyTime => studyDays > 0;

  /// A copy with [weekday]'s windows replaced.
  WeeklyAvailability withDay(int weekday, List<TimeWindow> windows) =>
      WeeklyAvailability({...days, weekday: windows});

  /// Short keys used in Firestore: mon, tue, ... sun.
  static const storageKeys = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];

  /// `{days: {mon: ["16:00-18:00"], ...}}`. The service adds `updatedAt`.
  Map<String, Object> toMap() => {
    'days': {
      for (var i = 0; i < 7; i++)
        storageKeys[i]: [
          for (final window in windowsOn(i + 1)) window.toStorage(),
        ],
    },
  };

  /// Reads a stored document. Missing or broken entries count as "no
  /// time", never as invented time.
  factory WeeklyAvailability.fromMap(Map<String, Object?> map) {
    final stored = map['days'];
    final days = <int, List<TimeWindow>>{};
    if (stored is Map) {
      for (var i = 0; i < 7; i++) {
        final list = stored[storageKeys[i]];
        if (list is List) {
          days[i + 1] = [for (final item in list) ?TimeWindow.tryParse(item)];
        }
      }
    }
    return WeeklyAvailability(days);
  }

  @override
  bool operator ==(Object other) {
    if (other is! WeeklyAvailability) return false;
    for (var weekday = 1; weekday <= 7; weekday++) {
      final a = windowsOn(weekday);
      final b = other.windowsOn(weekday);
      if (a.length != b.length) return false;
      for (var i = 0; i < a.length; i++) {
        if (a[i] != b[i]) return false;
      }
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll([
    for (var weekday = 1; weekday <= 7; weekday++)
      Object.hashAll(windowsOn(weekday)),
  ]);
}

/// A change for one specific date (PD-008): a day off, or different hours.
///
/// Stored at `users/{uid}/availability/weekly/exceptions/{yyyy-MM-dd}`.
class AvailabilityException {
  AvailabilityException({
    required DateTime date,
    List<TimeWindow> windows = const [],
  }) : date = DateKey.dateOnly(date),
       windows = List.unmodifiable([...windows]..sort());

  /// The calendar date this change applies to (time removed).
  final DateTime date;

  /// That date's windows instead of the usual ones. Empty means a day off.
  final List<TimeWindow> windows;

  bool get isDayOff => windows.isEmpty;

  /// Calculated available minutes on that date.
  int get minutes => windows.fold(0, (sum, window) => sum + window.minutes);

  /// Document id and stored date, e.g. "2026-12-18".
  String get key => DateKey.format(date);

  Map<String, Object> toMap() => {
    'date': key,
    'windows': [for (final window in windows) window.toStorage()],
  };

  /// Returns null when the stored date is broken, so it is skipped.
  static AvailabilityException? tryFromMap(Map<String, Object?> map) {
    final date = DateKey.tryParse(map['date'] as String?);
    if (date == null) return null;
    final list = map['windows'];
    return AvailabilityException(
      date: date,
      windows: [
        if (list is List)
          for (final item in list) ?TimeWindow.tryParse(item),
      ],
    );
  }

  @override
  bool operator ==(Object other) =>
      other is AvailabilityException &&
      other.date == date &&
      other.windows.length == windows.length &&
      [for (var i = 0; i < windows.length; i++) other.windows[i] == windows[i]]
          .every((same) => same);

  @override
  int get hashCode => Object.hash(date, Object.hashAll(windows));
}

/// The rules every day's windows must follow before they can be saved.
///
/// Settled here (they were open in Annex A, R-02):
/// - a window lasts at least [minWindowMinutes] (the shortest session, H6),
/// - windows on the same day may not overlap,
/// - at most [maxWindowsPerDay] windows per day, to keep setup simple.
abstract final class AvailabilityRules {
  static const minWindowMinutes = 15;
  static const maxWindowsPerDay = 4;

  /// How far ahead a date change may be set.
  static const maxExceptionDaysAhead = 365;

  /// A message saying what is wrong with one day's [windows], or null when
  /// they are fine. [dayName] is used in the message, e.g. "Monday".
  static String? checkDay(List<TimeWindow> windows, {required String dayName}) {
    if (windows.length > maxWindowsPerDay) {
      return '$dayName can have at most $maxWindowsPerDay study times.';
    }
    for (final window in windows) {
      if (window.end <= window.start) {
        return 'On $dayName, each study time must end after it starts.';
      }
      if (window.minutes < minWindowMinutes) {
        return 'On $dayName, each study time must be at least '
            '$minWindowMinutes minutes long.';
      }
    }
    final sorted = [...windows]..sort();
    for (var i = 1; i < sorted.length; i++) {
      if (sorted[i - 1].overlaps(sorted[i])) {
        return 'On $dayName, two study times overlap. Change one so they '
            'don\'t share any minutes.';
      }
    }
    return null;
  }

  /// A message for a date change, or null when it is fine.
  static String? checkException(
    AvailabilityException exception, {
    required DateTime today,
    required String dateName,
  }) {
    final day = DateKey.dateOnly(today);
    if (exception.date.isBefore(day)) {
      return 'Choose today or a later date.';
    }
    if (exception.date.difference(day).inDays > maxExceptionDaysAhead) {
      return 'Choose a date within the next year.';
    }
    return checkDay(exception.windows, dayName: dateName);
  }
}

/// The windows that actually apply on [date]: the date change if there is
/// one, otherwise the usual weekday's windows.
List<TimeWindow> windowsOnDate(
  DateTime date,
  WeeklyAvailability weekly,
  Iterable<AvailabilityException> exceptions,
) {
  final day = DateKey.dateOnly(date);
  for (final exception in exceptions) {
    if (exception.date == day) return exception.windows;
  }
  return weekly.windowsOn(day.weekday);
}
