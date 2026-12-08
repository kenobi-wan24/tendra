import 'package:flutter_test/flutter_test.dart';
import 'package:tendra/domain/models/availability.dart';

/// Availability rules (DEC-001 PD-008 and M15).
void main() {
  const afternoon = TimeWindow.hm(16, 0, 18, 0); // 2 h
  const evening = TimeWindow.hm(20, 0, 21, 30); // 1 h 30 min

  group('TimeWindow', () {
    test('length and overlap', () {
      expect(afternoon.minutes, 120);
      expect(afternoon.overlaps(evening), isFalse);
      expect(afternoon.overlaps(const TimeWindow.hm(17, 0, 19, 0)), isTrue);
      // Touching windows do not overlap.
      expect(afternoon.overlaps(const TimeWindow.hm(18, 0, 19, 0)), isFalse);
    });

    test('is stored as HH:mm-HH:mm and read back', () {
      expect(afternoon.toStorage(), '16:00-18:00');
      expect(TimeWindow.tryParse('16:00-18:00'), afternoon);
      expect(TimeWindow.tryParse('23:00-24:00')?.minutes, 60);
    });

    test('broken stored text is skipped, never guessed', () {
      expect(TimeWindow.tryParse('18:00-16:00'), isNull); // ends first
      expect(TimeWindow.tryParse('16:75-18:00'), isNull);
      expect(TimeWindow.tryParse('4pm-6pm'), isNull);
      expect(TimeWindow.tryParse(42), isNull);
    });
  });

  group('WeeklyAvailability', () {
    final weekly = WeeklyAvailability({
      DateTime.monday: [evening, afternoon], // given out of order
      DateTime.saturday: [const TimeWindow.hm(9, 0, 12, 0)],
    });

    test('daily minutes are calculated from the windows (M15)', () {
      expect(weekly.minutesOn(DateTime.monday), 210);
      expect(weekly.minutesOn(DateTime.saturday), 180);
      expect(weekly.minutesOn(DateTime.sunday), 0);
      expect(weekly.weeklyMinutes, 390);
      expect(weekly.studyDays, 2);
      expect(weekly.hasAnyTime, isTrue);
      expect(WeeklyAvailability.empty.hasAnyTime, isFalse);
    });

    test('windows are kept earliest first', () {
      expect(weekly.windowsOn(DateTime.monday), [afternoon, evening]);
    });

    test('round-trips through the stored map', () {
      final map = weekly.toMap();
      expect((map['days']! as Map)['mon'], ['16:00-18:00', '20:00-21:30']);
      expect((map['days']! as Map)['sun'], isEmpty);
      expect(WeeklyAvailability.fromMap(map), weekly);
    });

    test('a missing or broken document means no time, not invented time', () {
      expect(WeeklyAvailability.fromMap(const {}).hasAnyTime, isFalse);
      final broken = WeeklyAvailability.fromMap({
        'days': {
          'mon': ['nonsense', '16:00-18:00'],
          'tue': 'not a list',
        },
      });
      expect(broken.windowsOn(DateTime.monday), [afternoon]);
      expect(broken.windowsOn(DateTime.tuesday), isEmpty);
    });
  });

  group('AvailabilityRules.checkDay', () {
    String? check(List<TimeWindow> windows) =>
        AvailabilityRules.checkDay(windows, dayName: 'Monday');

    test('accepts no windows, one, or several apart', () {
      expect(check(const []), isNull);
      expect(check(const [afternoon]), isNull);
      expect(check(const [afternoon, evening]), isNull);
    });

    test('rejects overlapping windows', () {
      expect(
        check(const [afternoon, TimeWindow.hm(17, 30, 19, 0)]),
        'On Monday, two study times overlap. Change one so they don\'t '
        'share any minutes.',
      );
    });

    test('rejects windows shorter than the shortest session', () {
      expect(
        check(const [TimeWindow.hm(16, 0, 16, 10)]),
        'On Monday, each study time must be at least 15 minutes long.',
      );
      expect(check(const [TimeWindow.hm(16, 0, 16, 15)]), isNull);
    });

    test('rejects a window that ends before it starts', () {
      expect(
        check(const [TimeWindow(600, 540)]),
        'On Monday, each study time must end after it starts.',
      );
    });

    test('allows at most four windows a day', () {
      const four = [
        TimeWindow.hm(6, 0, 7, 0),
        TimeWindow.hm(8, 0, 9, 0),
        TimeWindow.hm(10, 0, 11, 0),
        TimeWindow.hm(12, 0, 13, 0),
      ];
      expect(check(four), isNull);
      expect(
        check([...four, const TimeWindow.hm(14, 0, 15, 0)]),
        'Monday can have at most 4 study times.',
      );
    });
  });

  group('date changes (exceptions)', () {
    final today = DateTime(2026, 12, 8, 9);
    final weekly = WeeklyAvailability({
      DateTime.friday: [afternoon],
    });

    test('a day off replaces the usual Friday', () {
      final friday = DateTime(2026, 12, 11);
      final dayOff = AvailabilityException(date: friday);
      expect(dayOff.isDayOff, isTrue);
      expect(windowsOnDate(friday, weekly, [dayOff]), isEmpty);
      // The next Friday is untouched.
      expect(
        windowsOnDate(DateTime(2026, 12, 18), weekly, [dayOff]),
        [afternoon],
      );
    });

    test('different hours replace the usual ones for that date only', () {
      final sunday = DateTime(2026, 12, 13);
      final change = AvailabilityException(
        date: sunday,
        windows: const [TimeWindow.hm(9, 0, 11, 0)],
      );
      expect(change.minutes, 120);
      expect(windowsOnDate(sunday, weekly, [change]), change.windows);
    });

    test('round-trips through the stored map', () {
      final change = AvailabilityException(
        date: DateTime(2026, 12, 13),
        windows: const [evening],
      );
      expect(change.key, '2026-12-13');
      expect(AvailabilityException.tryFromMap(change.toMap()), change);
      expect(AvailabilityException.tryFromMap(const {'date': 'nope'}), isNull);
    });

    test('must be today or later, and within a year', () {
      String? check(DateTime date) => AvailabilityRules.checkException(
        AvailabilityException(date: date),
        today: today,
        dateName: 'that day',
      );
      expect(check(DateTime(2026, 12, 8)), isNull); // today
      expect(check(DateTime(2026, 12, 7)), 'Choose today or a later date.');
      expect(
        check(DateTime(2028, 1, 1)),
        'Choose a date within the next year.',
      );
    });
  });
}
