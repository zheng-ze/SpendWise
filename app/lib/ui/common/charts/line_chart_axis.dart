import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:ocr/ocr.dart' show sameDouble;

const int maxAxisIntervals = 7;
const List<double> niceStepMantissas = [1, 2, 2.5, 5, 10];
const double minimumAxisStep = 1.0;
const double flatSpanFraction = 0.1;
const double decimalBase = 10;
const double fractionalMantissaMinPower = 10;
const double fractionalMantissa = 2.5;
const double emptyAxisValue = 0;

class LineChartAxis extends Equatable {
  const LineChartAxis({
    required this.minY,
    required this.maxY,
    required this.step,
  });

  final double minY;
  final double maxY;
  final double step;

  @override
  List<Object?> get props => [minY, maxY, step];
}

LineChartAxis lineChartAxis(List<double> balances) {
  final values = balances.isEmpty ? const [emptyAxisValue] : balances;
  final lo = values.fold(double.infinity, math.min);
  final hi = values.fold(double.negativeInfinity, math.max);
  final span = [
    hi - lo,
    hi.abs() * flatSpanFraction,
  ].fold(minimumAxisStep, math.max);
  final step = _niceStepAtLeast(
    math.max(span / maxAxisIntervals, minimumAxisStep),
  );
  final minY = (lo / step).floorToDouble() * step;
  final rawMaxY = (hi / step).ceilToDouble() * step;
  final maxY = sameDouble(rawMaxY, minY) ? rawMaxY + step : rawMaxY;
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
    sameDouble(mantissa, fractionalMantissa) &&
    power < fractionalMantissaMinPower;
