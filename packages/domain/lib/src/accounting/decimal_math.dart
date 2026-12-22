import 'package:decimal/decimal.dart';

const _quotientScale = 30;

Decimal roundWhole(Decimal value) => value.round();

Decimal floorWhole(Decimal value) => value.floor();

Decimal ceilWhole(Decimal value) => value.ceil();

BigInt roundedQuotient(Decimal numerator, Decimal denominator) =>
    roundWhole(_quotient(numerator, denominator)).toBigInt();

BigInt floorQuotient(Decimal numerator, Decimal denominator) =>
    floorWhole(_quotient(numerator, denominator)).toBigInt();

BigInt ceilQuotient(Decimal numerator, Decimal denominator) =>
    ceilWhole(_quotient(numerator, denominator)).toBigInt();

Decimal scaledQuotient(
  Decimal numerator,
  Decimal denominator, {
  required int scale,
}) => _quotient(numerator, denominator).round(scale: scale);

Decimal _quotient(Decimal numerator, Decimal denominator) =>
    (numerator / denominator).toDecimal(
      scaleOnInfinitePrecision: _quotientScale,
    );
