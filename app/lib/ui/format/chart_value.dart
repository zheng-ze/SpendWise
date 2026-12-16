import 'package:domain/domain.dart';

// MARK: - Constants
const _ratioScale = 12;

// MARK: - Helpers
/// The only place money becomes a double, and only for chart geometry.
double chartValue(Decimal amount) => amount.toDouble();

/// [part] over [whole] as a chart fraction; 0 when [whole] is zero.
double chartRatio(Decimal part, Decimal whole) {
  if (whole == Decimal.zero) return 0;
  return chartValue(scaledQuotient(part, whole, scale: _ratioScale));
}
