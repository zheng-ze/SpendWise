import 'package:collection/collection.dart';
import 'package:domain/domain.dart';
import 'package:meta/meta.dart';

// MARK: - Model

@immutable
class NetWorthPoint {
  NetWorthPoint({required DateTime month, required this.value})
    : month = startOfMonthUtc(month);

  final DateTime month;
  final Decimal value;

  @override
  bool operator ==(Object other) {
    return other is NetWorthPoint &&
        other.month == month &&
        other.value == value;
  }

  @override
  int get hashCode => Object.hash(month, value);

  @override
  String toString() =>
      'NetWorthPoint(month: $month, value: ${decimalText(value)})';
}

@immutable
class NetWorthChange {
  const NetWorthChange({
    required this.amount,
    required this.percent,
    required this.months,
  });

  final Decimal amount;

  final int months;

  final Decimal? percent;

  @override
  bool operator ==(Object other) {
    return other is NetWorthChange &&
        other.amount == amount &&
        other.percent == percent &&
        other.months == months;
  }

  @override
  int get hashCode => Object.hash(amount, percent, months);

  @override
  String toString() =>
      'NetWorthChange(amount: ${decimalText(amount)}, percent: ${decimalText(percent)}, months: $months)';
}

@immutable
class NetWorthSeries {
  NetWorthSeries({
    required List<NetWorthPoint> points,
    this.excludesDatedAhead = false,
  }) : points = List.unmodifiable(points),
       change = _changeOf(points);

  final List<NetWorthPoint> points;
  final NetWorthChange? change;

  final bool excludesDatedAhead;

  @override
  bool operator ==(Object other) {
    return other is NetWorthSeries &&
        other.excludesDatedAhead == excludesDatedAhead &&
        _pointsEquality.equals(other.points, points);
  }

  @override
  int get hashCode => Object.hash(excludesDatedAhead, Object.hashAll(points));

  @override
  String toString() =>
      'NetWorthSeries(points: $points, excludesDatedAhead: $excludesDatedAhead)';
}

// MARK: - Change

const _pointsEquality = ListEquality<NetWorthPoint>();

const int _percentScale = -1;
const int _monthsPerYear = 12;
final Decimal _tenthsOfPercentPerUnit = Decimal.fromInt(1000);

NetWorthChange? _changeOf(List<NetWorthPoint> points) {
  if (points.length < 2) return null;
  final first = points.first;
  final last = points.last;
  final amount = last.value - first.value;
  final months =
      (last.month.year - first.month.year) * _monthsPerYear +
      last.month.month -
      first.month.month;
  if (first.value <= Decimal.zero) {
    return NetWorthChange(amount: amount, percent: null, months: months);
  }
  final tenths = roundedQuotient(amount * _tenthsOfPercentPerUnit, first.value);
  final percent = Decimal.fromBigInt(tenths).shift(_percentScale);
  return NetWorthChange(amount: amount, percent: percent, months: months);
}
