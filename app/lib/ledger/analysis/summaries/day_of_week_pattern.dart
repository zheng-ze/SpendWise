import 'package:domain/domain.dart';
import 'package:flutter/foundation.dart';
import 'package:spendwise/ledger/analysis/insights/usual_baseline.dart';
import 'package:spendwise/ledger/analysis/scope.dart';

// MARK: - Constants

const int _daysInWeek = 7;
const Duration _oneDay = Duration(days: 1);

// MARK: - Weekday

@immutable
class WeekdayAverage {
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
  bool operator ==(Object other) {
    return other is WeekdayAverage &&
        other.weekday == weekday &&
        other.total == total &&
        other.dayCount == dayCount &&
        other.average == average;
  }

  @override
  int get hashCode => Object.hash(weekday, total, dayCount, average);
}

// MARK: - Result

@immutable
class DayOfWeekPattern {
  DayOfWeekPattern({
    required this.window,
    required List<WeekdayAverage> weekdays,
    required this.highestWeekday,
  }) : weekdays = List.unmodifiable(weekdays);

  final DateRange window;

  final List<WeekdayAverage> weekdays;

  final int? highestWeekday;

  @override
  bool operator ==(Object other) {
    return other is DayOfWeekPattern &&
        other.window == window &&
        listEquals(other.weekdays, weekdays) &&
        other.highestWeekday == highestWeekday;
  }

  @override
  int get hashCode =>
      Object.hash(window, Object.hashAll(weekdays), highestWeekday);
}

// MARK: - Query

DayOfWeekPattern dayOfWeekPattern({
  required Iterable<AnalysisItem> items,
  required LedgerState ledger,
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

Set<DateTime> _contributingMonths(LedgerState ledger) {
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
