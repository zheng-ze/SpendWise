import 'package:decimal/decimal.dart';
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
class PlansCashFlow {
  PlansCashFlow({
    required List<CashFlowPoint> days,
    required this.end,
    required this.lowest,
  }) : days = List.unmodifiable(days);

  final List<CashFlowPoint> days;
  final CashFlowPoint end;
  final CashFlowPoint lowest;

  @override
  bool operator ==(Object other) {
    return other is PlansCashFlow &&
        _samePoints(other.days, days) &&
        other.end == end &&
        other.lowest == lowest;
  }

  @override
  int get hashCode => Object.hash(Object.hashAll(days), end, lowest);

  @override
  String toString() =>
      'PlansCashFlow(days: ${days.length}, end: $end, lowest: $lowest)';
}

bool _samePoints(List<CashFlowPoint> a, List<CashFlowPoint> b) {
  if (a.length != b.length) return false;
  for (var index = 0; index < a.length; index++) {
    if (a[index] != b[index]) return false;
  }
  return true;
}
