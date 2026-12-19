import 'package:decimal/decimal.dart';

const _quotientScale = 30;

BigInt roundedQuotient(Decimal numerator, Decimal denominator) =>
    _quotient(numerator, denominator).round(scale: 0).toBigInt();

BigInt floorQuotient(Decimal numerator, Decimal denominator) =>
    _quotient(numerator, denominator).floor(scale: 0).toBigInt();

BigInt ceilQuotient(Decimal numerator, Decimal denominator) =>
    _quotient(numerator, denominator).ceil(scale: 0).toBigInt();

Decimal scaledQuotient(
  Decimal numerator,
  Decimal denominator, {
  required int scale,
}) => _quotient(numerator, denominator).round(scale: scale);

Decimal _quotient(Decimal numerator, Decimal denominator) =>
    (numerator / denominator).toDecimal(
      scaleOnInfinitePrecision: _quotientScale,
    );
