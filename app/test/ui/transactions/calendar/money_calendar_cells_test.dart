import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ui/transactions/calendar/money_calendar_cells.dart';
import 'package:spendwise/ui/transactions/daily_list/day_sections.dart';

final _month = DateTime.utc(2026, 6);
final _today = DateTime.utc(2026, 6, 10);

DaySection _section(int day, {int income = 0, int expenses = 0}) => DaySection(
  date: DateTime.utc(2026, 6, day),
  rows: const [],
  income: Decimal.fromInt(income),
  expenses: Decimal.fromInt(expenses),
);

MoneyCalendarCell _cellOn(List<MoneyCalendarCell> cells, int day) =>
    cells.firstWhere((cell) => cell.date.day == day);

void main() {
  test('returns one cell per day of the month', () {
    final cells = moneyCalendarCells(const [], _month, _today);

    expect(cells, hasLength(30));
    expect(cells.first.date, DateTime.utc(2026, 6, 1));
    expect(cells.last.date, DateTime.utc(2026, 6, 30));
  });

  test('the highest-spend day gets the top level', () {
    final cells = moneyCalendarCells(
      [_section(3, expenses: 40), _section(4, expenses: 100)],
      _month,
      _today,
    );

    expect(_cellOn(cells, 4).spendLevel, spendIntensityLevels);
  });

  test('a smaller spend gets a proportionally lower level', () {
    final cells = moneyCalendarCells(
      [_section(3, expenses: 40), _section(4, expenses: 100)],
      _month,
      _today,
    );

    expect(_cellOn(cells, 3).spendLevel, 2);
  });

  test('a tiny spend rounds up to level 1', () {
    final cells = moneyCalendarCells(
      [_section(3, expenses: 1), _section(4, expenses: 1000)],
      _month,
      _today,
    );

    expect(_cellOn(cells, 3).spendLevel, 1);
  });

  test('a zero-spend day and a day without records get level 0', () {
    final cells = moneyCalendarCells(
      [_section(3, income: 50), _section(4, expenses: 100)],
      _month,
      _today,
    );

    expect(_cellOn(cells, 3).spendLevel, 0);
    expect(_cellOn(cells, 5).spendLevel, 0);
  });

  test('an income day has hasIncome and an expense-only day does not', () {
    final cells = moneyCalendarCells(
      [_section(3, income: 50), _section(4, expenses: 10)],
      _month,
      _today,
    );

    expect(_cellOn(cells, 3).hasIncome, isTrue);
    expect(_cellOn(cells, 4).hasIncome, isFalse);
    expect(_cellOn(cells, 5).hasIncome, isFalse);
  });

  test('net is income minus expenses for days with records only', () {
    final cells = moneyCalendarCells(
      [_section(3, income: 50, expenses: 80)],
      _month,
      _today,
    );

    expect(_cellOn(cells, 3).net, Decimal.fromInt(-30));
    expect(_cellOn(cells, 4).net, isNull);
  });

  test('only today is marked, and only when today is in the month', () {
    final inMonth = moneyCalendarCells(const [], _month, _today);
    final otherMonth = moneyCalendarCells(
      const [],
      _month,
      DateTime.utc(2026, 7, 10),
    );

    expect(inMonth.where((cell) => cell.isToday).map((cell) => cell.date.day), [
      10,
    ]);
    expect(otherMonth.any((cell) => cell.isToday), isFalse);
  });

  test('today with a time of day still marks its calendar day', () {
    final cells = moneyCalendarCells(
      const [],
      _month,
      DateTime.utc(2026, 6, 10, 23, 30),
    );

    expect(_cellOn(cells, 10).isToday, isTrue);
  });

  test('a month without spend gives all level 0', () {
    final cells = moneyCalendarCells([_section(3, income: 50)], _month, _today);

    expect(cells.every((cell) => cell.spendLevel == 0), isTrue);
  });

  test('sections outside the month are ignored', () {
    final cells = moneyCalendarCells(
      [
        DaySection(
          date: DateTime.utc(2026, 5, 31),
          rows: const [],
          income: Decimal.zero,
          expenses: Decimal.fromInt(500),
        ),
        _section(3, expenses: 10),
      ],
      _month,
      _today,
    );

    expect(_cellOn(cells, 3).spendLevel, spendIntensityLevels);
  });

  test('cells with equal fields are equal', () {
    final a = moneyCalendarCells([_section(3, income: 5)], _month, _today);
    final b = moneyCalendarCells([_section(3, income: 5)], _month, _today);

    expect(a, b);
    expect(a.first.hashCode, b.first.hashCode);
    expect(_cellOn(a, 3), isNot(_cellOn(a, 4)));
  });
}
