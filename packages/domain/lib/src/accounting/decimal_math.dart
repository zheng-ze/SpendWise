import 'package:decimal/decimal.dart';

const _quotientScale = 30;

/// The exact quotient rounded half away from zero.
BigInt roundedQuotient(Decimal numerator, Decimal denominator) =>
    _quotient(numerator, denominator).round(scale: 0).toBigInt();

/// The quotient rounded toward negative infinity.
BigInt floorQuotient(Decimal numerator, Decimal denominator) =>
    _quotient(numerator, denominator).floor(scale: 0).toBigInt();

/// The quotient rounded toward positive infinity.
BigInt ceilQuotient(Decimal numerator, Decimal denominator) =>
    _quotient(numerator, denominator).ceil(scale: 0).toBigInt();

/// The quotient at [scale] fraction digits, rounded half away from zero.
Decimal scaledQuotient(
  Decimal numerator,
  Decimal denominator, {
  required int scale,
}) => _quotient(numerator, denominator).round(scale: scale);

Decimal _quotient(Decimal numerator, Decimal denominator) =>
    (numerator / denominator).toDecimal(
      scaleOnInfinitePrecision: _quotientScale,
    );
