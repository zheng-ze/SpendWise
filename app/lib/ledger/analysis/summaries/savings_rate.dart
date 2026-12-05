import 'package:decimal/decimal.dart';
import 'package:domain/domain.dart';
import 'package:flutter/foundation.dart';
import 'package:spendwise/ledger/analysis/insights/completeness.dart';
import 'package:spendwise/ledger/analysis/summaries/month_spread.dart';

// MARK: - Constants

const int _percentScale = 12;

final Decimal _hundred = Decimal.fromInt(100);

// MARK: - Month

@immutable
class SavingsRateMonth {
  const SavingsRateMonth({
    required this.month,
    required this.window,
    required this.income,
    required this.spending,
    required this.completeness,
    required this.ratePercent,
  });

  final DateTime month;

  final DateRange window;

  final Decimal income;

  final Decimal spending;

  final PeriodCompleteness completeness;

  final Decimal? ratePercent;

  @override
  bool operator ==(Object other) {
    return other is SavingsRateMonth &&
        other.month == month &&
        other.window == window &&
        other.income == income &&
        other.spending == spending &&
        other.completeness == completeness &&
        other.ratePercent == ratePercent;
  }

  @override
  int get hashCode =>
      Object.hash(month, window, income, spending, completeness, ratePercent);
}

// MARK: - Result

@immutable
class SavingsRate {
  const SavingsRate({
    required this.endMonth,
    required this.months,
    required this.averageRatePercent,
    required this.averagedMonthCount,
  });

  final DateTime endMonth;

  final List<SavingsRateMonth> months;

  final Decimal? averageRatePercent;

  final int averagedMonthCount;

  @override
  bool operator ==(Object other) {
    return other is SavingsRate &&
        other.endMonth == endMonth &&
        listEquals(other.months, months) &&
        other.averageRatePercent == averageRatePercent &&
        other.averagedMonthCount == averagedMonthCount;
  }

  @override
  int get hashCode => Object.hash(
    endMonth,
    Object.hashAll(months),
    averageRatePercent,
    averagedMonthCount,
  );
}

// MARK: - Query

SavingsRate savingsRate({
  required Iterable<AnalysisItem> items,
  required DateTime endMonth,
  required DateTime? firstRecordMonth,
  required DateTime today,
}) {
  final list = items.toList();
  final income = _spread(
    list,
    endMonth,
    CategoryKind.income,
    firstRecordMonth,
    today,
  );
  final expense = _spread(
    list,
    endMonth,
    CategoryKind.expense,
    firstRecordMonth,
    today,
  );
  final months = <SavingsRateMonth>[];
  for (var index = 0; index < income.slots.length; index++) {
    months.add(
      _month(
        incomeSlot: income.slots[index],
        spendingSlot: expense.slots[index],
        firstRecordMonth: firstRecordMonth,
        today: today,
      ),
    );
  }
  final averaged = months.where(_isAveraged).toList();
  return SavingsRate(
    endMonth: income.endMonth,
    months: List.unmodifiable(months),
    averageRatePercent: _mean(averaged),
    averagedMonthCount: averaged.length,
  );
}

// MARK: - Helpers

MonthSpread _spread(
  List<AnalysisItem> items,
  DateTime endMonth,
  CategoryKind kind,
  DateTime? firstRecordMonth,
  DateTime today,
) {
  return monthSpread(
    items: items,
    endMonth: endMonth,
    kind: kind,
    firstRecordMonth: firstRecordMonth,
    today: today,
  );
}

SavingsRateMonth _month({
  required MonthSlot incomeSlot,
  required MonthSlot spendingSlot,
  required DateTime? firstRecordMonth,
  required DateTime today,
}) {
  final income = incomeSlot.total;
  final spending = spendingSlot.total;
  final completeness = classifyPeriod(
    window: incomeSlot.window,
    firstRecordMonth: firstRecordMonth,
    today: today,
  );
  return SavingsRateMonth(
    month: incomeSlot.month,
    window: incomeSlot.window,
    income: income,
    spending: spending,
    completeness: completeness,
    ratePercent: _rate(income: income, spending: spending),
  );
}

Decimal? _rate({required Decimal income, required Decimal spending}) {
  if (income <= Decimal.zero) return null;
  return (_hundred * (income - spending) / income).toDecimal(
    scaleOnInfinitePrecision: _percentScale,
  );
}

bool _isAveraged(SavingsRateMonth month) {
  return month.completeness == PeriodCompleteness.complete &&
      month.ratePercent != null;
}

Decimal? _mean(List<SavingsRateMonth> months) {
  if (months.isEmpty) return null;
  var sum = Decimal.zero;
  for (final month in months) {
    sum += month.ratePercent ?? Decimal.zero;
  }
  return (sum / Decimal.fromInt(months.length)).toDecimal(
    scaleOnInfinitePrecision: _percentScale,
  );
}
