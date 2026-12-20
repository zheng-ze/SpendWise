import 'package:domain/domain.dart';
import 'package:equatable/equatable.dart';

class SubscriptionPlan extends Equatable {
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
  List<Object?> get props => [planID, name, frequency, amount, monthlyAmount];

  @override
  String toString() =>
      'SubscriptionPlan(planID: $planID, name: $name, frequency: ${frequency.code}, '
      'amount: ${decimalText(amount)}, monthlyAmount: ${decimalText(monthlyAmount)})';
}

class UpcomingCharge extends Equatable {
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
  List<Object?> get props => [planID, name, amount, date];

  @override
  String toString() =>
      'UpcomingCharge(planID: $planID, name: $name, amount: ${decimalText(amount)}, '
      'date: $date)';
}

class Subscriptions extends Equatable {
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
  List<Object?> get props => [plans, monthlyTotal, nextCharges];

  @override
  String toString() =>
      'Subscriptions(plans: ${plans.length}, monthlyTotal: ${decimalText(monthlyTotal)}, '
      'nextCharges: $nextCharges)';
}
