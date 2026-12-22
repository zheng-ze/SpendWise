import 'package:analysis/analysis_failure.dart';
import 'package:analysis/read_models/analysis_item.dart';
import 'package:domain/domain.dart';
import 'package:equatable/equatable.dart';

class TodaySummary extends Equatable {
  const TodaySummary({
    required this.day,
    required this.spent,
    required this.dailyGuide,
    required this.monthlyCap,
  });

  final DateTime day;

  final Decimal spent;

  final Decimal? dailyGuide;

  final Decimal? monthlyCap;

  @override
  List<Object?> get props => [day, spent, dailyGuide, monthlyCap];
}

TodaySummary todaySummary({
  required LedgerView ledger,
  required List<AnalysisItem> items,
  required DateTime today,
}) {
  final day = startOfDayUtc(today);
  final monthlyCap = _monthlyCap(ledger);
  var spent = Decimal.zero;
  for (final item in items) {
    if (item.kind == CategoryKind.expense && item.date == day) {
      spent += item.amount;
    }
  }
  return TodaySummary(
    day: day,
    spent: spent,
    dailyGuide: _dailyGuide(monthlyCap, day),
    monthlyCap: monthlyCap,
  );
}

Decimal? _dailyGuide(Decimal? limit, DateTime day) {
  if (limit == null) return null;
  final days = daysInMonth(day);
  final padded = limit + Decimal.parse('0.5') * Decimal.fromInt(days);
  return Decimal.fromBigInt(floorQuotient(padded, Decimal.fromInt(days)));
}

Decimal? _monthlyCap(LedgerView ledger) {
  Budget? budget;
  for (final candidate in ledger.budgets.values) {
    if (candidate.categoryID != null) continue;
    if (budget != null) {
      throw const InconsistentLedger('More than one unscoped budget exists.');
    }
    budget = candidate;
  }
  if (budget == null) return null;
  return budget.limit;
}
