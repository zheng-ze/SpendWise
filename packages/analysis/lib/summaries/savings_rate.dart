import 'package:analysis/insights/completeness.dart';
import 'package:analysis/read_models/analysis_item.dart';
import 'package:analysis/summaries/month_spread.dart';
import 'package:decimal/decimal.dart';
import 'package:domain/domain.dart';
import 'package:equatable/equatable.dart';

const int _percentScale = 12;

final Decimal _hundred = Decimal.fromInt(100);

// MARK: - Month

class SavingsRateMonth extends Equatable {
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
  List<Object?> get props => [
    month,
    window,
    income,
    spending,
    completeness,
    ratePercent,
  ];
}

// MARK: - Result

class SavingsRate extends Equatable {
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
  List<Object?> get props => [
    endMonth,
    months,
    averageRatePercent,
    averagedMonthCount,
  ];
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
