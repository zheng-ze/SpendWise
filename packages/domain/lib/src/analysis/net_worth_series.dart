import 'package:decimal/decimal.dart';
import 'package:domain/src/time/calendar_month.dart';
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
  String toString() => 'NetWorthPoint(month: $month, value: $value)';
}

@immutable
class NetWorthChange {
  const NetWorthChange({required this.amount, required this.percent});

  final Decimal amount;

  final Decimal? percent;

  @override
  bool operator ==(Object other) {
    return other is NetWorthChange &&
        other.amount == amount &&
        other.percent == percent;
  }

  @override
  int get hashCode => Object.hash(amount, percent);

  @override
  String toString() => 'NetWorthChange(amount: $amount, percent: $percent)';
}

@immutable
class NetWorthSeries {
  NetWorthSeries({required List<NetWorthPoint> points})
    : points = List.unmodifiable(points),
      change = _changeOf(points);

  final List<NetWorthPoint> points;
  final NetWorthChange? change;

  @override
  bool operator ==(Object other) {
    return other is NetWorthSeries && _samePoints(other.points, points);
  }

  @override
  int get hashCode => Object.hashAll(points);

  @override
  String toString() => 'NetWorthSeries(points: $points)';
}

// MARK: - Change

const int _percentTenthsPerPercent = 10;
const int _percentPointsPerUnit = 100;
const int _percentScale = -1;

NetWorthChange? _changeOf(List<NetWorthPoint> points) {
  if (points.length < 2) return null;
  final first = points.first.value;
  final amount = points.last.value - first;
  if (first <= Decimal.zero) {
    return NetWorthChange(amount: amount, percent: null);
  }
  final tenths =
      (amount *
              Decimal.fromInt(
                _percentPointsPerUnit * _percentTenthsPerPercent,
              ) /
              first)
          .round();
  final percent = Decimal.fromBigInt(tenths).shift(_percentScale);
  return NetWorthChange(amount: amount, percent: percent);
}

bool _samePoints(List<NetWorthPoint> a, List<NetWorthPoint> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
