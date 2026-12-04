import 'package:decimal/decimal.dart';
import 'package:domain/src/analysis/plan_outlook.dart';
import 'package:domain/src/analysis/plans_cash_flow.dart';
import 'package:domain/src/ledger_state/ledger_state.dart';
import 'package:domain/src/time/calendar_day.dart';

const int _windowDays = 31;

PlansCashFlow plansCashFlow({
  required LedgerState ledger,
  required Set<String> spendableAccountIDs,
  required DateTime today,
}) {
  final day = startOfDayUtc(today);
  final spendable = spendableAccountIDsIn(ledger, spendableAccountIDs);
  final lastDay = day.add(const Duration(days: _windowDays - 1));
  final occurrences = projectedOccurrences(ledger, today: day, upTo: lastDay);

  final effectByDate = <DateTime, Decimal>{};
  for (final occurrence in occurrences) {
    final effect = spendableEffect(occurrence.entry, spendable);
    effectByDate.update(
      occurrence.date,
      (total) => total + effect,
      ifAbsent: () => effect,
    );
  }

  var balance = bookedSpendableBalance(ledger, spendable, day);
  final points = <CashFlowPoint>[];
  for (var offset = 0; offset < _windowDays; offset++) {
    final date = day.add(Duration(days: offset));
    balance += effectByDate[date] ?? Decimal.zero;
    points.add(CashFlowPoint(date: date, balance: balance));
  }

  var lowest = points.first;
  for (final point in points) {
    if (point.balance < lowest.balance) lowest = point;
  }
  return PlansCashFlow(days: points, end: points.last, lowest: lowest);
}
