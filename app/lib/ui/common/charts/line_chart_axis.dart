import 'dart:math' as math;

import 'package:flutter/foundation.dart';

const int maxAxisIntervals = 7;
const List<double> niceStepMantissas = [1, 2, 2.5, 5, 10];
const double minimumAxisStep = 1.0;
const double flatSpanFraction = 0.1;
const double decimalBase = 10;
const double fractionalMantissaMinPower = 10;
const double fractionalMantissa = 2.5;
const double emptyAxisValue = 0;

@immutable
class LineChartAxis {
  const LineChartAxis({
    required this.minY,
    required this.maxY,
    required this.step,
  });

  final double minY;
  final double maxY;
  final double step;

  @override
  bool operator ==(Object other) =>
      other is LineChartAxis &&
      other.minY == minY &&
      other.maxY == maxY &&
      other.step == step;

  @override
  int get hashCode => Object.hash(minY, maxY, step);
}

LineChartAxis lineChartAxis(List<double> balances) {
  final values = balances.isEmpty ? const [emptyAxisValue] : balances;
  final lo = values.reduce(math.min);
  final hi = values.reduce(math.max);
  final span = [
    hi - lo,
    hi.abs() * flatSpanFraction,
    minimumAxisStep,
  ].reduce(math.max);
  final step = _niceStepAtLeast(
    math.max(span / maxAxisIntervals, minimumAxisStep),
  );
  final minY = (lo / step).floorToDouble() * step;
  final rawMaxY = (hi / step).ceilToDouble() * step;
  final maxY = rawMaxY == minY ? rawMaxY + step : rawMaxY;
  return LineChartAxis(minY: minY, maxY: maxY, step: step);
}

double _niceStepAtLeast(double target) {
  var power = 1.0;
  while (true) {
    for (final mantissa in niceStepMantissas) {
      final candidate = mantissa * power;
      if (_isFractionalStepDisallowed(mantissa, power)) continue;
      if (candidate >= target) return candidate;
    }
    power *= decimalBase;
  }
}

bool _isFractionalStepDisallowed(double mantissa, double power) =>
    mantissa == fractionalMantissa && power < fractionalMantissaMinPower;
