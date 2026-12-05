import 'package:domain/domain.dart';
import 'package:flutter/foundation.dart';

// MARK: - Constants

const int _monthsInWindow = 12;
const int _shareTenthsPerWhole = 1000;
const int _tenthsScale = 1;

final Decimal _hundred = Decimal.fromInt(100);

// MARK: - Result

@immutable
class FixedVsFlexible {
  const FixedVsFlexible({
    required this.endMonth,
    required this.window,
    required this.total,
    required this.plannedRecurring,
    required this.everyday,
    required this.plannedSharePercent,
    required this.everydaySharePercent,
  });

  final DateTime endMonth;

  final DateRange window;

  final Decimal total;

  final Decimal plannedRecurring;

  final Decimal everyday;

  final Decimal? plannedSharePercent;

  final Decimal? everydaySharePercent;

  @override
  bool operator ==(Object other) {
    return other is FixedVsFlexible &&
        other.endMonth == endMonth &&
        other.window == window &&
        other.total == total &&
        other.plannedRecurring == plannedRecurring &&
        other.everyday == everyday &&
        other.plannedSharePercent == plannedSharePercent &&
        other.everydaySharePercent == everydaySharePercent;
  }

  @override
  int get hashCode => Object.hash(
    endMonth,
    window,
    total,
    plannedRecurring,
    everyday,
    plannedSharePercent,
    everydaySharePercent,
  );
}

// MARK: - Query

FixedVsFlexible fixedVsFlexible({
  required Iterable<AnalysisItem> items,
  required LedgerState state,
  required DateTime endMonth,
  required DateTime today,
}) {
  final end = monthWindow(endMonth).start;
  final window = DateRange(
    DateTime.utc(end.year, end.month - (_monthsInWindow - 1), 1),
    monthWindow(end).end,
  );
  final total = _expenseSum(items, window);
  final planned = _plannedSum(state: state, window: window, today: today);
  final plannedShare = _plannedShare(planned: planned, total: total);
  return FixedVsFlexible(
    endMonth: end,
    window: window,
    total: total,
    plannedRecurring: planned,
    everyday: total - planned,
    plannedSharePercent: plannedShare,
    everydaySharePercent: plannedShare == null ? null : _hundred - plannedShare,
  );
}

// MARK: - Helpers

Decimal _expenseSum(Iterable<AnalysisItem> items, DateRange window) {
  var sum = Decimal.zero;
  for (final item in items) {
    if (item.kind != CategoryKind.expense) continue;
    if (!window.contains(item.date)) continue;
    sum += item.amount;
  }
  return sum;
}

Decimal _plannedSum({
  required LedgerState state,
  required DateRange window,
  required DateTime today,
}) {
  final generatedIDs = planGeneratedEntryIDs(
    ledger: state,
    window: window,
    today: today,
  );
  final allSourceIDs = state.moneySources.keys.toSet();
  var sum = Decimal.zero;
  for (final id in generatedIDs) {
    final entry = state.entries[id];
    if (entry == null || entry.kind != EntryKind.expense) continue;
    final classified = Accounting.classify(entry, allSourceIDs, state);
    sum += _expenseSum(classified, window);
  }
  return sum;
}

Decimal? _plannedShare({required Decimal planned, required Decimal total}) {
  if (total == Decimal.zero) return null;
  final tenths = (planned * Decimal.fromInt(_shareTenthsPerWhole) / total)
      .round();
  return Decimal.fromBigInt(tenths).shift(-_tenthsScale);
}
