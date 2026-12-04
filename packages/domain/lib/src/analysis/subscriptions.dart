import 'package:decimal/decimal.dart';
import 'package:domain/src/ids.dart';
import 'package:domain/src/plans/plan_scheduling.dart';
import 'package:domain/src/time/calendar_day.dart';
import 'package:meta/meta.dart';

// MARK: - Model

@immutable
class SubscriptionPlan {
  SubscriptionPlan({
    required String planID,
    required this.name,
    required this.frequency,
    required this.amount,
    required this.monthlyAmount,
  }) : planID = normalizedID(planID);

  final String planID;
  final String name;
  final RecurrenceFrequency frequency;
  final Decimal amount;
  final Decimal monthlyAmount;

  @override
  bool operator ==(Object other) {
    return other is SubscriptionPlan &&
        other.planID == planID &&
        other.name == name &&
        other.frequency == frequency &&
        other.amount == amount &&
        other.monthlyAmount == monthlyAmount;
  }

  @override
  int get hashCode =>
      Object.hash(planID, name, frequency, amount, monthlyAmount);

  @override
  String toString() =>
      'SubscriptionPlan(planID: $planID, name: $name, frequency: $frequency, '
      'amount: $amount, monthlyAmount: $monthlyAmount)';
}

@immutable
class UpcomingCharge {
  UpcomingCharge({
    required String planID,
    required this.name,
    required this.amount,
    required DateTime date,
  }) : planID = normalizedID(planID),
       date = startOfDayUtc(date);

  final String planID;
  final String name;
  final Decimal amount;
  final DateTime date;

  @override
  bool operator ==(Object other) {
    return other is UpcomingCharge &&
        other.planID == planID &&
        other.name == name &&
        other.amount == amount &&
        other.date == date;
  }

  @override
  int get hashCode => Object.hash(planID, name, amount, date);

  @override
  String toString() =>
      'UpcomingCharge(planID: $planID, name: $name, amount: $amount, '
      'date: $date)';
}

@immutable
class Subscriptions {
  Subscriptions({
    required List<SubscriptionPlan> plans,
    required this.monthlyTotal,
    required List<UpcomingCharge> nextCharges,
  }) : plans = List.unmodifiable(plans),
       nextCharges = List.unmodifiable(nextCharges);

  final List<SubscriptionPlan> plans;
  final Decimal monthlyTotal;
  final List<UpcomingCharge> nextCharges;

  int get planCount => plans.length;

  @override
  bool operator ==(Object other) {
    return other is Subscriptions &&
        _sameItems(other.plans, plans) &&
        other.monthlyTotal == monthlyTotal &&
        _sameItems(other.nextCharges, nextCharges);
  }

  @override
  int get hashCode => Object.hash(
    Object.hashAll(plans),
    monthlyTotal,
    Object.hashAll(nextCharges),
  );

  @override
  String toString() =>
      'Subscriptions(plans: ${plans.length}, monthlyTotal: $monthlyTotal, '
      'nextCharges: $nextCharges)';
}

bool _sameItems<T>(List<T> a, List<T> b) {
  if (a.length != b.length) return false;
  for (var index = 0; index < a.length; index++) {
    if (a[index] != b[index]) return false;
  }
  return true;
}
