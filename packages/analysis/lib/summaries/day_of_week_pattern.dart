import 'package:analysis/insights/usual_baseline.dart';
import 'package:analysis/read_models/analysis_item.dart';
import 'package:analysis/scope.dart';
import 'package:domain/domain.dart';
import 'package:equatable/equatable.dart';

const int _daysInWeek = 7;
const Duration _oneDay = Duration(days: 1);

// MARK: - Weekday

class WeekdayAverage extends Equatable {
  const WeekdayAverage({
    required this.weekday,
    required this.total,
    required this.dayCount,
    required this.average,
  });

  final int weekday;

  final Decimal total;

  final int dayCount;

  final Decimal? average;

  @override
  List<Object?> get props => [weekday, total, dayCount, average];
}

// MARK: - Result

class DayOfWeekPattern extends Equatable {
  DayOfWeekPattern({
    required this.window,
    required List<WeekdayAverage> weekdays,
    required this.highestWeekday,
  }) : weekdays = List.unmodifiable(weekdays);

  final DateRange window;

  final List<WeekdayAverage> weekdays;

  final int? highestWeekday;

  @override
  List<Object?> get props => [window, weekdays, highestWeekday];
}

// MARK: - Query

DayOfWeekPattern dayOfWeekPattern({
  required Iterable<AnalysisItem> items,
  required LedgerView ledger,
  required DateRange window,
  required DateTime today,
}) {
  final normalized = normalizedWindow(window);
  final counted = _countedRange(normalized, startOfDayUtc(today));
  final months = _contributingMonths(ledger);
  final dayCounts = _dayCounts(counted, months);
  final totals = _weekdayTotals(items, counted, months);
  final weekdays = [
    for (var index = 0; index < _daysInWeek; index++)
      _weekdayAverage(
        weekday: DateTime.monday + index,
        total: totals[index],
        dayCount: dayCounts[index],
      ),
  ];
  return DayOfWeekPattern(
    window: normalized,
    weekdays: weekdays,
    highestWeekday: _highestWeekday(weekdays),
  );
}

// MARK: - Helpers

DateRange _countedRange(DateRange window, DateTime today) {
  final dayAfterToday = today.add(_oneDay);
  final end = dayAfterToday.isBefore(window.end) ? dayAfterToday : window.end;
  return DateRange(window.start, end);
}

Set<DateTime> _contributingMonths(LedgerView ledger) {
  return {
    for (final entry in ledger.entries.values) startOfMonthUtc(entry.date),
  };
}

List<int> _dayCounts(DateRange counted, Set<DateTime> months) {
  final counts = List<int>.filled(_daysInWeek, 0);
  for (
    var day = counted.start;
    day.isBefore(counted.end);
    day = day.add(_oneDay)
  ) {
    if (!months.contains(startOfMonthUtc(day))) continue;
    counts[day.weekday - DateTime.monday]++;
  }
  return counts;
}

List<Decimal> _weekdayTotals(
  Iterable<AnalysisItem> items,
  DateRange counted,
  Set<DateTime> months,
) {
  final totals = List<Decimal>.filled(_daysInWeek, Decimal.zero);
  for (final item in items) {
    if (item.kind != CategoryKind.expense) continue;
    final day = item.date;
    if (!counted.contains(day)) continue;
    if (!months.contains(startOfMonthUtc(day))) continue;
    totals[day.weekday - DateTime.monday] += item.amount;
  }
  return totals;
}

WeekdayAverage _weekdayAverage({
  required int weekday,
  required Decimal total,
  required int dayCount,
}) {
  return WeekdayAverage(
    weekday: weekday,
    total: total,
    dayCount: dayCount,
    average: dayCount == 0 ? null : roundedCents(total, dayCount),
  );
}

int? _highestWeekday(List<WeekdayAverage> weekdays) {
  int? highest;
  var highestAverage = Decimal.zero;
  for (final entry in weekdays) {
    final average = entry.average;
    if (average == null || average <= highestAverage) continue;
    highest = entry.weekday;
    highestAverage = average;
  }
  return highest;
}
