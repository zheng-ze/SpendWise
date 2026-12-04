import 'package:decimal/decimal.dart';
import 'package:domain/src/analysis/plan_outlook.dart';
import 'package:domain/src/analysis/subscriptions.dart';
import 'package:domain/src/ledger_state/ledger_state.dart';
import 'package:domain/src/plans/plan_scheduling.dart';
import 'package:domain/src/plans/recurring_plan.dart';
import 'package:domain/src/time/calendar_day.dart';

const int _charges = 2;
const int _centsPerUnit = 100;
const int _centsScale = -2;

typedef _Listed = ({
  SubscriptionPlan plan,
  DateTime nextDate,
  List<UpcomingCharge> charges,
});

Subscriptions subscriptions({
  required LedgerState ledger,
  required DateTime today,
}) {
  final day = startOfDayUtc(today);
  final listed = <_Listed>[];
  for (final plan in ledger.plans.values) {
    final entry = _listedOrNull(ledger, plan, day);
    if (entry != null) listed.add(entry);
  }
  listed.sort(_byNextDateNameID);

  final plans = [for (final item in listed) item.plan];
  final charges = [for (final item in listed) ...item.charges]
    ..sort(_chargeOrder);
  var monthlyTotal = Decimal.zero;
  for (final plan in plans) {
    monthlyTotal += plan.monthlyAmount;
  }
  return Subscriptions(
    plans: plans,
    monthlyTotal: monthlyTotal,
    nextCharges: charges.take(_charges).toList(),
  );
}

_Listed? _listedOrNull(LedgerState ledger, RecurringPlan plan, DateTime day) {
  final template = plan.template;
  if (template.isTransfer || template.amount >= Decimal.zero) return null;

  final upcoming = nextProjectedOccurrences(
    ledger,
    plan,
    today: day,
    count: _charges,
  );
  if (upcoming.isEmpty) return null;

  final magnitude = -template.amount;
  final subscription = SubscriptionPlan(
    planID: plan.id,
    name: template.name,
    frequency: plan.frequency,
    amount: magnitude,
    monthlyAmount: _monthlyAmount(magnitude, plan.frequency),
  );
  final charges = [
    for (final occurrence in upcoming)
      UpcomingCharge(
        planID: plan.id,
        name: template.name,
        amount: magnitude,
        date: occurrence.date,
      ),
  ];
  return (plan: subscription, nextDate: upcoming.first.date, charges: charges);
}

Decimal _monthlyAmount(Decimal magnitude, RecurrenceFrequency frequency) {
  final (numerator, denominator) = switch (frequency) {
    RecurrenceFrequency.weekly => (52, 12),
    RecurrenceFrequency.biweekly => (26, 12),
    RecurrenceFrequency.monthly => (1, 1),
    RecurrenceFrequency.quarterly => (1, 3),
    RecurrenceFrequency.yearly => (1, 12),
  };
  // Exact rational rounded once; magnitudes are positive, so half away from zero is half-up.
  final cents =
      (magnitude *
              Decimal.fromInt(numerator * _centsPerUnit) /
              Decimal.fromInt(denominator))
          .round();
  return Decimal.fromBigInt(cents).shift(_centsScale);
}

int _byNextDateNameID(_Listed a, _Listed b) {
  final byDate = a.nextDate.compareTo(b.nextDate);
  if (byDate != 0) return byDate;
  final byName = a.plan.name.compareTo(b.plan.name);
  if (byName != 0) return byName;
  return a.plan.planID.compareTo(b.plan.planID);
}

int _chargeOrder(UpcomingCharge a, UpcomingCharge b) {
  final byDate = a.date.compareTo(b.date);
  if (byDate != 0) return byDate;
  final byName = a.name.compareTo(b.name);
  if (byName != 0) return byName;
  return a.planID.compareTo(b.planID);
}
