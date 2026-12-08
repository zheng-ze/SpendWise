import 'package:decimal/decimal.dart';
import 'package:domain/src/analysis/plan_outlook.dart';
import 'package:domain/src/analysis/plans_cash_flow.dart';
import 'package:domain/src/ledger_state/ledger_state.dart';
import 'package:domain/src/time/calendar_day.dart';

const int _windowDays = 31;

PlansCashFlow plansCashFlow({
  required LedgerState ledger,
  required DateTime today,
}) {
  final day = startOfDayUtc(today);
  final spendable = spendableAccountIDs(ledger);
  final lastDay = day.add(const Duration(days: _windowDays - 1));
  final projected = projectedOccurrences(ledger, today: day, upTo: lastDay);

  final effectByDate = <DateTime, Decimal>{};
  final occurrences = <CashFlowOccurrence>[];
  for (final occurrence in projected) {
    final effect = spendableEffect(occurrence.entry, spendable);
    occurrences.add(
      CashFlowOccurrence(
        planID: occurrence.planID,
        date: occurrence.date,
        entry: occurrence.entry,
        effect: effect,
      ),
    );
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
  occurrences.sort(_byDateNamePlan);
  return PlansCashFlow(
    days: points,
    end: points.last,
    lowest: lowest,
    occurrences: occurrences,
  );
}

int _byDateNamePlan(CashFlowOccurrence a, CashFlowOccurrence b) {
  final byDate = a.date.compareTo(b.date);
  if (byDate != 0) return byDate;
  final byName = a.entry.name.compareTo(b.entry.name);
  if (byName != 0) return byName;
  return a.planID.compareTo(b.planID);
}
