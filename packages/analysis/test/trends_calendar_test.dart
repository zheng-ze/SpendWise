import 'package:analysis/breakdowns/scoped_trend.dart';
import 'package:analysis/trends/trends_calendar.dart';
import 'package:test/test.dart';

final _today = DateTime.utc(2026, 10, 15);
final int _currentMonth = monthSerial(_today);
final TrendsGrid _monthGrid = TrendsContext(
  currentMonth: _currentMonth,
).grid(AnalysisPeriodMode.month);
final _bounds = TrendsBounds.fromFirstRecord(
  DateTime.utc(2020, 3),
  _currentMonth,
);

void main() {
  test('a context for today carries the month serial of that day', () {
    final context = TrendsContext.forToday(_today, bounds: _bounds);

    expect(context.currentMonth, _currentMonth);
    expect(context.bounds, _bounds);
    expect(TrendsContext.forToday(_today).bounds, isNull);
  });

  test('month serials round trip across year zero', () {
    for (final serial in [-13, -12, -1, 0, 11, 12]) {
      final month = monthStartOf(serial);

      expect(monthSerial(month), serial);
      expect(yearOfMonth(serial), month.year);
      expect(monthNumberOf(serial), month.month);
    }
  });

  group('bounds from the first record', () {
    test('an empty ledger or a future first record does not page back', () {
      final empty = TrendsBounds.fromFirstRecord(null, _currentMonth);
      final future = TrendsBounds.fromFirstRecord(
        DateTime.utc(2027),
        _currentMonth,
      );

      expect(empty.earliestMonthEnd, _currentMonth);
      expect(empty.earliestYearEnd, 2026);
      expect(future.earliestMonthEnd, _currentMonth);
      expect(future.earliestYearEnd, 2026);
    });

    test('pages back in whole twelve-month and three-year spans', () {
      final bounds = _bounds;

      expect(bounds.earliestMonthEnd, _currentMonth - 72);
      expect(bounds.earliestYearEnd, 2020);
    });
  });

  group('grid', () {
    test('month grid aligns to the calendar year and clamps the selection', () {
      final grid = _monthGrid;
      final basis = grid.basis(_currentMonth + 30, _currentMonth + 30);

      expect(monthStartOf(basis.end), DateTime.utc(2029, 12));
      expect(monthStartOf(basis.selected), DateTime.utc(2029, 4));
      expect(grid.clampSelected(basis.end - 40, basis.end), basis.end - 11);
    });

    test('month grid stops only at complete runtime calendar years', () {
      final grid = _monthGrid;
      final firstJanuary = monthSerial(DateTime.utc(-271820));
      final lastDecember = monthSerial(DateTime.utc(275759, 12));
      final firstPage = grid.basis(firstJanuary, firstJanuary);
      final lastPage = grid.basis(lastDecember, lastDecember);

      expect(monthStartOf(firstPage.end), DateTime.utc(-271820, 12));
      expect(monthStartOf(firstPage.selected), DateTime.utc(-271820));
      expect(grid.canPage(firstPage.end, -1), isFalse);
      expect(monthStartOf(lastPage.end), DateTime.utc(275759, 12));
      expect(grid.canPage(lastPage.end, 1), isFalse);
      expect(
        grid.basis(firstJanuary - 12, firstJanuary - 12).selected,
        firstJanuary,
      );
    });

    test('year grid pages three years between the bounds', () {
      final bounds = _bounds;
      final grid = TrendsContext(
        currentMonth: _currentMonth,
        bounds: bounds,
      ).grid(AnalysisPeriodMode.year);

      expect(grid.basis(2030, 2030).end, 2026);
      expect(grid.canPage(2026, -1), isTrue);
      expect(grid.canPage(2023, -1), isTrue);
      expect(grid.canPage(2020, -1), isFalse);
      expect(grid.canPage(2026, 1), isFalse);
    });

    test('a year grid without bounds cannot page', () {
      final grid = TrendsContext(
        currentMonth: _currentMonth,
      ).grid(AnalysisPeriodMode.year);

      expect(grid.canPage(2026, -1), isFalse);
      expect(grid.basis(2010, 2010).end, 2011);
    });
  });
}
