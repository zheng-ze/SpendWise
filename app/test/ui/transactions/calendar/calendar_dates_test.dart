import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ui/transactions/calendar/calendar_dates.dart';

List<int?> _dayNumbers(DateTime month) => [
  for (final week in mondayStartWeeks(month))
    for (final cell in week) cell?.day,
];

void main() {
  group('mondayStartWeeks', () {
    test('a month starting on Monday has no leading blanks', () {
      final month = DateTime.utc(2026, 6);
      expect(month.weekday, DateTime.monday);

      final weeks = mondayStartWeeks(month);

      expect(weeks.first.first, DateTime.utc(2026, 6));
      expect(weeks, hasLength(5));
      expect(weeks.every((week) => week.length == 7), isTrue);
      expect(weeks.last.skip(2), everyElement(isNull));
    });

    test('a month starting on Sunday has six leading blanks', () {
      final month = DateTime.utc(2026, 2);
      expect(month.weekday, DateTime.sunday);

      final first = mondayStartWeeks(month).first;

      expect(first.take(6), everyElement(isNull));
      expect(first.last, DateTime.utc(2026, 2));
    });

    test('a 31-day month starting on Saturday spans six weeks', () {
      final month = DateTime.utc(2026, 8);
      expect(month.weekday, DateTime.saturday);

      final weeks = mondayStartWeeks(month);

      expect(weeks, hasLength(6));
      expect(weeks.last.first, DateTime.utc(2026, 8, 31));
      expect(weeks.last.skip(1), everyElement(isNull));
    });

    test('a leap-year February lists 29 days and a common one lists 28', () {
      final leap = _dayNumbers(DateTime.utc(2028, 2)).whereType<int>();
      final common = _dayNumbers(DateTime.utc(2027, 2)).whereType<int>();

      expect(leap, List<int>.generate(29, (i) => i + 1));
      expect(common, List<int>.generate(28, (i) => i + 1));
    });

    test('cells are UTC midnight dates of the named month', () {
      final cells = mondayStartWeeks(DateTime.utc(2026, 6, 17, 13, 45))
          .expand((week) => week)
          .whereType<DateTime>();

      expect(cells, everyElement(predicate<DateTime>((d) => d.isUtc)));
      expect(cells.first, DateTime.utc(2026, 6));
      expect(cells.last, DateTime.utc(2026, 6, 30));
    });
  });

  group('defaultCalendarDay', () {
    final month = DateTime.utc(2026, 6);

    test('returns today when it falls in the month', () {
      final today = DateTime.utc(2026, 6, 17, 13, 45);

      expect(defaultCalendarDay(month, today), DateTime.utc(2026, 6, 17));
    });

    test('returns day 1 when today is in another month', () {
      expect(
        defaultCalendarDay(month, DateTime.utc(2026, 7, 2)),
        DateTime.utc(2026, 6),
      );
      expect(
        defaultCalendarDay(month, DateTime.utc(2025, 6, 17)),
        DateTime.utc(2026, 6),
      );
    });
  });

  group('selectedCalendarDay', () {
    final month = DateTime.utc(2026, 6);
    final today = DateTime.utc(2026, 6, 17);

    test('returns the normalized selected day when it is in the month', () {
      final selected = DateTime.utc(2026, 6, 5, 9, 30);

      expect(
        selectedCalendarDay(month, today, selected),
        DateTime.utc(2026, 6, 5),
      );
    });

    test('falls back to the default day when nothing is selected', () {
      expect(selectedCalendarDay(month, today, null), today);
      expect(
        selectedCalendarDay(month, DateTime.utc(2026, 8, 1), null),
        DateTime.utc(2026, 6),
      );
    });

    test('falls back to the default day for a day of another month', () {
      expect(
        selectedCalendarDay(month, today, DateTime.utc(2026, 5, 31)),
        today,
      );
    });
  });

  group('calendarDaySemanticsLabel', () {
    final day = DateTime.utc(2026, 7, 7);

    String label({
      bool today = false,
      bool recorded = false,
      bool plan = false,
    }) => calendarDaySemanticsLabel(
      day,
      isToday: today,
      isRecorded: recorded,
      isPlan: plan,
    );

    test('a plain day reads only its full date', () {
      expect(label(), 'Tuesday, 7 July 2026');
    });

    test('each flag adds its own description', () {
      expect(label(today: true), 'Tuesday, 7 July 2026, today');
      expect(
        label(recorded: true),
        'Tuesday, 7 July 2026, has recorded entries',
      );
      expect(label(plan: true), 'Tuesday, 7 July 2026, has a plan due');
    });

    test('all flags combine in a fixed order', () {
      expect(
        label(today: true, recorded: true, plan: true),
        'Tuesday, 7 July 2026, today, has recorded entries, has a plan due',
      );
    });
  });
}
