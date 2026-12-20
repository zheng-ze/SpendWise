import 'package:decimal/decimal.dart';
import 'package:intl/intl.dart';
import 'package:spendwise/ui/format/format_locale.dart';

enum AmountKind { income, expense, transfer }

const _groupSize = 3;

const _keptFractionDigits = 2;

const _inspectedFractionDigits = 3;

final _fractionOverflow = BigInt.from(100);

const _signedPercentFractionDigits = 1;

final NumberFormat _percent = NumberFormat.percentPattern(formatLocale)
  ..maximumFractionDigits = 0;

String _groupedInteger(String digits) {
  final buffer = StringBuffer();
  final offset = digits.length % _groupSize;
  if (offset > 0) buffer.write(digits.substring(0, offset));
  for (var i = offset; i < digits.length; i += _groupSize) {
    if (buffer.isNotEmpty) buffer.write(',');
    buffer.write(digits.substring(i, i + _groupSize));
  }
  if (buffer.isEmpty) buffer.write('0');
  return buffer.toString();
}

String _roundedTwoPlaces(Decimal magnitude, {required bool grouped}) {
  final parts = magnitude.toString().split('.');
  final intPart = parts[0];
  final fraction = (parts.length > 1 ? parts[1] : '').padRight(
    _inspectedFractionDigits,
    '0',
  );
  var kept = BigInt.parse(fraction.substring(0, _keptFractionDigits));
  final rest = fraction.substring(_keptFractionDigits);
  final first = rest[0];
  final tail = rest.substring(1);
  final roundUp =
      first.compareTo('5') > 0 ||
      (first == '5' && (tail.contains(RegExp('[1-9]')) || kept.isOdd));
  var integer = BigInt.parse(intPart.isEmpty ? '0' : intPart);
  if (roundUp) {
    kept += BigInt.one;
    if (kept == _fractionOverflow) {
      kept = BigInt.zero;
      integer += BigInt.one;
    }
  }
  final integerText = integer.toString();
  final body = grouped ? _groupedInteger(integerText) : integerText;
  return '$body.${kept.toString().padLeft(_keptFractionDigits, '0')}';
}

BigInt _roundedWhole(Decimal magnitude) {
  final parts = magnitude.toString().split('.');
  var integer = BigInt.parse(parts[0].isEmpty ? '0' : parts[0]);
  final fraction = parts.length > 1 ? parts[1] : '';
  if (fraction.isEmpty) return integer;
  final first = fraction[0];
  final tail = fraction.substring(1);
  final roundUp =
      first.compareTo('5') > 0 ||
      (first == '5' && (tail.contains(RegExp('[1-9]')) || integer.isOdd));
  if (roundUp) integer += BigInt.one;
  return integer;
}

String formatMoney(Decimal amount, {bool symbol = true}) {
  final negative = amount < Decimal.zero;
  final body = _roundedTwoPlaces(amount.abs(), grouped: true);
  return '${negative ? '-' : ''}${symbol ? r'S$' : ''}$body';
}

String formatSignedMoney(
  Decimal amount, {
  AmountKind? kind,
  bool symbol = true,
}) {
  final prefix = switch (kind) {
    AmountKind.income => '+',
    AmountKind.expense => '-',
    AmountKind.transfer => '',
    null =>
      amount > Decimal.zero
          ? '+'
          : amount < Decimal.zero
          ? '-'
          : '',
  };
  final body = _roundedTwoPlaces(amount.abs(), grouped: true);
  return '$prefix${symbol ? r'S$' : ''}$body';
}

String formatPlainAmount(Decimal amount) {
  final negative = amount < Decimal.zero;
  final body = _roundedTwoPlaces(amount.abs(), grouped: false);
  return '${negative ? '-' : ''}$body';
}

String formatWholeAmount(Decimal amount) {
  final negative = amount < Decimal.zero;
  final digits = _roundedWhole(amount.abs()).toString();
  return '${negative ? '-' : ''}${_groupedInteger(digits)}';
}

String formatPercent(double fraction) => _percent.format(fraction);

String formatFixedPercent(Decimal percent, {required int fractionDigits}) =>
    percent.toStringAsFixed(fractionDigits);

String formatSignedPercent(
  Decimal percent, {
  int fractionDigits = _signedPercentFractionDigits,
}) {
  final prefix = percent > Decimal.zero ? '+' : '';
  return '$prefix${formatFixedPercent(percent, fractionDigits: fractionDigits)}%';
}
