import 'package:domain/domain.dart';
import 'package:equatable/equatable.dart';

class NetWorthPoint extends Equatable {
  NetWorthPoint({required DateTime month, required this.value})
    : month = startOfMonthUtc(month);

  final DateTime month;
  final Decimal value;

  @override
  List<Object?> get props => [month, value];

  @override
  String toString() =>
      'NetWorthPoint(month: $month, value: ${decimalText(value)})';
}

class NetWorthChange extends Equatable {
  const NetWorthChange({
    required this.amount,
    required this.percent,
    required this.months,
  });

  final Decimal amount;

  final int months;

  final Decimal? percent;

  @override
  List<Object?> get props => [amount, percent, months];

  @override
  String toString() =>
      'NetWorthChange(amount: ${decimalText(amount)}, percent: ${decimalText(percent)}, months: $months)';
}

class NetWorthSeries extends Equatable {
  NetWorthSeries({
    required List<NetWorthPoint> points,
    this.excludesDatedAhead = false,
  }) : points = List.unmodifiable(points),
       change = _changeOf(points);

  final List<NetWorthPoint> points;
  final NetWorthChange? change;

  final bool excludesDatedAhead;

  @override
  List<Object?> get props => [excludesDatedAhead, points];

  @override
  String toString() =>
      'NetWorthSeries(points: $points, excludesDatedAhead: $excludesDatedAhead)';
}

const int _percentScale = -1;
const int _monthsPerYear = 12;
final Decimal _tenthsOfPercentPerUnit = Decimal.fromInt(1000);

NetWorthChange? _changeOf(List<NetWorthPoint> points) {
  if (points case [final first, ..., final last]) {
    return _changeBetween(first, last);
  }
  return null;
}

NetWorthChange _changeBetween(NetWorthPoint first, NetWorthPoint last) {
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
