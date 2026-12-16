import 'package:domain/domain.dart';
import 'package:test/test.dart';
import 'package:test_support/test_support.dart';

void main() {
  test('startOfDayUtcKeepsTheCalendarDayItNames', () {
    expect(
      startOfDayUtc(localDateTime(2026, 3, 14, 23, 59)),
      DateTime.utc(2026, 3, 14),
    );
  });

  test('shiftMonthThenClampDayClampsTheRequestedDayIntoTheShiftedMonth', () {
    final from = DateTime.utc(2026, 3, 31);

    expect(
      shiftMonthThenClampDayUtc(from, -1, day: 31),
      DateTime.utc(2026, 2, 28),
    );
    expect(
      shiftMonthThenClampDayUtc(from, -1, day: 25),
      DateTime.utc(2026, 2, 25),
    );
    expect(
      shiftMonthThenClampDayUtc(from, 0, day: 31),
      DateTime.utc(2026, 3, 31),
    );
  });

  test('shiftMonthThenClampDayClampsToFebruary29InALeapYear', () {
    expect(
      shiftMonthThenClampDayUtc(DateTime.utc(2028, 1, 15), 1, day: 31),
      DateTime.utc(2028, 2, 29),
    );
  });

  test('shiftMonthThenClampDayCrossesTheYearBoundaryInBothDirections', () {
    expect(
      shiftMonthThenClampDayUtc(DateTime.utc(2026, 1, 15), -1, day: 25),
      DateTime.utc(2025, 12, 25),
    );
    expect(
      shiftMonthThenClampDayUtc(DateTime.utc(2026, 12, 15), 1, day: 3),
      DateTime.utc(2027, 1, 3),
    );
    expect(
      shiftMonthThenClampDayUtc(DateTime.utc(2026, 1, 15), -14, day: 30),
      DateTime.utc(2024, 11, 30),
    );
  });

  test('shiftMonthThenClampDayIgnoresTheSourceDayOfMonth', () {
    expect(
      shiftMonthThenClampDayUtc(DateTime.utc(2026, 3, 31), -2, day: 1),
      DateTime.utc(2026, 1, 1),
    );
    expect(
      shiftMonthThenClampDayUtc(DateTime.utc(2026, 3, 1), -2, day: 1),
      DateTime.utc(2026, 1, 1),
    );
  });

  test('shiftMonthThenClampDayLandsInTheShiftedMonthNotTheClampedOne', () {
    expect(
      shiftMonthThenClampDayUtc(DateTime.utc(2026, 1, 15), 1, day: 30),
      DateTime.utc(2026, 2, 28),
    );
  });

  group('day arithmetic', () {
    test('addDays moves across month and year boundaries', () {
      expect(addDays(DateTime.utc(2026, 1, 31), 1), DateTime.utc(2026, 2));
      expect(addDays(DateTime.utc(2026, 12, 31), 1), DateTime.utc(2027));
      expect(addDays(DateTime.utc(2026, 3, 1), -1), DateTime.utc(2026, 2, 28));
    });

    test('addDays crosses a DST change by exactly whole days', () {
      expect(addDays(DateTime.utc(2026, 3, 7), 2), DateTime.utc(2026, 3, 9));
      expect(addDays(DateTime.utc(2026, 10, 31), 2), DateTime.utc(2026, 11, 2));
    });

    test('addDays keeps the time of day', () {
      final date = DateTime.utc(2026, 3, 7, 13, 45, 6, 7, 8);
      expect(addDays(date, 3), DateTime.utc(2026, 3, 10, 13, 45, 6, 7, 8));
    });

    test('addDays reads a local date by its fields and returns UTC', () {
      final result = addDays(localDateTime(2026, 3, 7, 9), 1);
      expect(result, DateTime.utc(2026, 3, 8, 9));
      expect(result.isUtc, isTrue);
    });

    test('subtractDays is addDays backwards', () {
      expect(
        subtractDays(DateTime.utc(2026, 3, 1), 1),
        DateTime.utc(2026, 2, 28),
      );
      expect(
        subtractDays(DateTime.utc(2026, 3, 1), -1),
        DateTime.utc(2026, 3, 2),
      );
    });

    test('daysBetween counts whole days with the sign of the direction', () {
      final from = DateTime.utc(2026, 3, 1);
      expect(daysBetween(from, DateTime.utc(2026, 3, 8)), 7);
      expect(daysBetween(DateTime.utc(2026, 3, 8), from), -7);
      expect(daysBetween(from, from), 0);
    });

    test('daysBetween truncates a partial day', () {
      final from = DateTime.utc(2026, 3, 1);
      expect(daysBetween(from, DateTime.utc(2026, 3, 2, 23, 59)), 1);
    });

    test('daysBetween ignores the zone of a local value', () {
      final from = localDateTime(2026, 3, 7);
      expect(daysBetween(from, localDateTime(2026, 3, 9)), 2);
    });
  });
}
