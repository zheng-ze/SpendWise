import 'package:domain/domain.dart';
import 'package:equatable/equatable.dart';
import 'package:spendwise/ui/transactions/daily_list/day_sections.dart';

const spendIntensityLevels = 4;

class MoneyCalendarCell extends Equatable {
  const MoneyCalendarCell({
    required this.date,
    required this.spendLevel,
    required this.hasIncome,
    required this.net,
    required this.isToday,
  });

  final DateTime date;
  final int spendLevel;
  final bool hasIncome;
  final Decimal? net;
  final bool isToday;

  @override
  List<Object?> get props => [date, spendLevel, hasIncome, net, isToday];
}

List<MoneyCalendarCell> moneyCalendarCells(
  Iterable<DaySection> sections,
  DateTime month,
  DateTime today,
) {
  final first = startOfMonthUtc(month);
  final todayDay = startOfDayUtc(today);
  final byDay = {
    for (final section in sections) startOfDayUtc(section.date): section,
  };
  final days = [
    for (var day = 1; day <= daysInMonth(month); day++)
      DateTime.utc(first.year, first.month, day),
  ];
  final maxExpenses = days
      .map((day) => byDay[day]?.expenses ?? Decimal.zero)
      .fold(Decimal.zero, (best, value) => value > best ? value : best);

  return [
    for (final day in days)
      _cell(day, byDay[day], maxExpenses, isToday: day == todayDay),
  ];
}

MoneyCalendarCell _cell(
  DateTime day,
  DaySection? section,
  Decimal maxExpenses, {
  required bool isToday,
}) {
  return MoneyCalendarCell(
    date: day,
    spendLevel: section == null
        ? 0
        : _spendLevel(section.expenses, maxExpenses),
    hasIncome: section != null && section.income > Decimal.zero,
    net: section == null ? null : section.income - section.expenses,
    isToday: isToday,
  );
}

int _spendLevel(Decimal expenses, Decimal maxExpenses) {
  if (expenses <= Decimal.zero || maxExpenses <= Decimal.zero) return 0;
  final scaled = expenses * Decimal.fromInt(spendIntensityLevels);
  final level = ceilQuotient(scaled, maxExpenses);
  return level.toInt();
}
