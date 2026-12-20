import 'package:domain/domain.dart';
import 'package:equatable/equatable.dart';

class CashFlowPoint extends Equatable {
  CashFlowPoint({required DateTime date, required this.balance})
    : date = startOfDayUtc(date);

  final DateTime date;
  final Decimal balance;

  @override
  List<Object?> get props => [date, balance];

  @override
  String toString() =>
      'CashFlowPoint(date: $date, balance: ${decimalText(balance)})';
}

class CashFlowOccurrence extends Equatable {
  CashFlowOccurrence({
    required String planID,
    required DateTime date,
    required this.entry,
    required this.effect,
  }) : planID = normalizedID(planID),
       date = startOfDayUtc(date);

  final String planID;
  final DateTime date;
  final Entry entry;
  final Decimal effect;

  @override
  List<Object?> get props => [planID, date, entry, effect];

  @override
  String toString() =>
      'CashFlowOccurrence(planID: $planID, date: $date, effect: ${decimalText(effect)})';
}

class PlansCashFlow extends Equatable {
  PlansCashFlow({
    required List<CashFlowPoint> days,
    required this.end,
    required this.lowest,
    required List<CashFlowOccurrence> occurrences,
  }) : days = List.unmodifiable(days),
       occurrences = List.unmodifiable(occurrences);

  final List<CashFlowPoint> days;
  final CashFlowPoint end;
  final CashFlowPoint lowest;
  final List<CashFlowOccurrence> occurrences;

  @override
  List<Object?> get props => [days, end, lowest, occurrences];

  @override
  String toString() =>
      'PlansCashFlow(days: ${days.length}, end: $end, lowest: $lowest, '
      'occurrences: ${occurrences.length})';
}
