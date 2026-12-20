import 'package:analysis/read_models/plan_outlook.dart';
import 'package:analysis/read_models/plans_cash_flow.dart';
import 'package:domain/domain.dart';

const int _windowDays = 31;

PlansCashFlow plansCashFlow({
  required LedgerView ledger,
  required DateTime today,
}) {
  final day = startOfDayUtc(today);
  final spendable = spendableAccountIDs(ledger);
  final lastDay = addDays(day, _windowDays - 1);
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
  CashFlowPoint pointOn(DateTime date) {
    balance += effectByDate[date] ?? Decimal.zero;
    return CashFlowPoint(date: date, balance: balance);
  }

  var end = pointOn(day);
  var lowest = end;
  final points = [end];
  for (var offset = 1; offset < _windowDays; offset++) {
    end = pointOn(addDays(day, offset));
    points.add(end);
    if (end.balance < lowest.balance) lowest = end;
  }
  occurrences.sort(_byDateNamePlan);
  return PlansCashFlow(
    days: points,
    end: end,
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
