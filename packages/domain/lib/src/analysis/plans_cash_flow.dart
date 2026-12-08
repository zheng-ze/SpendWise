import 'package:decimal/decimal.dart';
import 'package:domain/src/entries/entry.dart';
import 'package:domain/src/ids.dart';
import 'package:domain/src/time/calendar_day.dart';
import 'package:meta/meta.dart';

// MARK: - Model

@immutable
class CashFlowPoint {
  CashFlowPoint({required DateTime date, required this.balance})
    : date = startOfDayUtc(date);

  final DateTime date;
  final Decimal balance;

  @override
  bool operator ==(Object other) {
    return other is CashFlowPoint &&
        other.date == date &&
        other.balance == balance;
  }

  @override
  int get hashCode => Object.hash(date, balance);

  @override
  String toString() => 'CashFlowPoint(date: $date, balance: $balance)';
}

@immutable
class CashFlowOccurrence {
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
  bool operator ==(Object other) {
    return other is CashFlowOccurrence &&
        other.planID == planID &&
        other.date == date &&
        other.entry == entry &&
        other.effect == effect;
  }

  @override
  int get hashCode => Object.hash(planID, date, entry, effect);

  @override
  String toString() =>
      'CashFlowOccurrence(planID: $planID, date: $date, effect: $effect)';
}

@immutable
class PlansCashFlow {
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
  bool operator ==(Object other) {
    return other is PlansCashFlow &&
        _samePoints(other.days, days) &&
        other.end == end &&
        other.lowest == lowest &&
        _sameOccurrences(other.occurrences, occurrences);
  }

  @override
  int get hashCode => Object.hash(
    Object.hashAll(days),
    end,
    lowest,
    Object.hashAll(occurrences),
  );

  @override
  String toString() =>
      'PlansCashFlow(days: ${days.length}, end: $end, lowest: $lowest, '
      'occurrences: ${occurrences.length})';
}

bool _samePoints(List<CashFlowPoint> a, List<CashFlowPoint> b) {
  if (a.length != b.length) return false;
  for (var index = 0; index < a.length; index++) {
    if (a[index] != b[index]) return false;
  }
  return true;
}

bool _sameOccurrences(List<CashFlowOccurrence> a, List<CashFlowOccurrence> b) {
  if (a.length != b.length) return false;
  for (var index = 0; index < a.length; index++) {
    if (a[index] != b[index]) return false;
  }
  return true;
}
