import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ui/format/money_format.dart';

void main() {
  Decimal dec(String value) => Decimal.parse(value);

  group('formatMoney', () {
    test('shows the symbol with grouping and two decimal places', () {
      expect(formatMoney(dec('3200')), r'S$3,200.00');
      expect(formatMoney(dec('1234567.5')), r'S$1,234,567.50');
      expect(formatMoney(dec('0')), r'S$0.00');
    });

    test('shows the magnitude of a negative amount with a leading minus', () {
      expect(formatMoney(dec('-42.5')), r'-S$42.50');
    });

    test('a bare variant omits the symbol but keeps grouping and sign', () {
      expect(formatMoney(dec('3200'), symbol: false), '3,200.00');
      expect(formatMoney(dec('-42.5'), symbol: false), '-42.50');
    });

    test('rounds half even without converting through double', () {
      expect(formatMoney(dec('1.005')), r'S$1.00');
      expect(formatMoney(dec('1.015')), r'S$1.02');
      expect(formatMoney(dec('1.025')), r'S$1.02');
      expect(formatMoney(dec('2.675')), r'S$2.68');
    });
  });

  group('formatSignedMoney', () {
    test('income is prefixed positive and expense negative', () {
      expect(
        formatSignedMoney(dec('12.5'), kind: AmountKind.income),
        r'+S$12.50',
      );
      expect(
        formatSignedMoney(dec('12.5'), kind: AmountKind.expense),
        r'-S$12.50',
      );
    });

    test('a transfer carries no sign', () {
      expect(
        formatSignedMoney(dec('12.5'), kind: AmountKind.transfer),
        r'S$12.50',
      );
    });

    test('without a kind the sign follows the value', () {
      expect(formatSignedMoney(dec('3032.6')), r'+S$3,032.60');
      expect(formatSignedMoney(dec('-167.4')), r'-S$167.40');
      expect(formatSignedMoney(dec('0')), r'S$0.00');
    });

    test('a bare variant omits the symbol but keeps the sign', () {
      expect(
        formatSignedMoney(dec('12.5'), kind: AmountKind.income, symbol: false),
        '+12.50',
      );
      expect(formatSignedMoney(dec('-167.4'), symbol: false), '-167.40');
    });
  });

  group('formatPlainAmount', () {
    test('has two decimal places, no grouping and no symbol', () {
      expect(formatPlainAmount(dec('3200')), '3200.00');
      expect(formatPlainAmount(dec('-7.5')), '-7.50');
    });

    test('rounds half even rather than truncating', () {
      expect(formatPlainAmount(dec('1.006')), '1.01');
      expect(formatPlainAmount(dec('1.004')), '1.00');
      expect(formatPlainAmount(dec('1.005')), '1.00');
      expect(formatPlainAmount(dec('1.015')), '1.02');
    });
  });

  group('formatFixedPercent', () {
    test('keeps the requested fraction digits', () {
      expect(
        formatFixedPercent(Decimal.parse('12.345'), fractionDigits: 1),
        '12.3',
      );
      expect(formatFixedPercent(Decimal.parse('5'), fractionDigits: 2), '5.00');
    });
  });

  group('formatWholeAmount', () {
    test('groups thousands with no symbol and no decimals', () {
      expect(formatWholeAmount(dec('12500')), '12,500');
      expect(formatWholeAmount(dec('1234567')), '1,234,567');
    });

    test('zero has no grouping or decimals', () {
      expect(formatWholeAmount(dec('0')), '0');
    });

    test('a value already whole keeps its digits and drops the decimals', () {
      expect(formatWholeAmount(dec('3200.00')), '3,200');
    });

    test('a negative amount keeps a leading minus', () {
      expect(formatWholeAmount(dec('-12500')), '-12,500');
    });

    test('rounds half even to a whole number', () {
      expect(formatWholeAmount(dec('1234.5')), '1,234');
      expect(formatWholeAmount(dec('1235.5')), '1,236');
      expect(formatWholeAmount(dec('999.6')), '1,000');
    });
  });

  test('formatSignedPercent signs gains and keeps one fraction digit', () {
    expect(formatSignedPercent(Decimal.parse('152.7')), '+152.7%');
    expect(formatSignedPercent(Decimal.parse('150')), '+150.0%');
    expect(formatSignedPercent(Decimal.parse('-66.7')), '-66.7%');
    expect(formatSignedPercent(Decimal.zero), '0.0%');
  });

  test('formatSignedPercent honours the fraction digits', () {
    expect(
      formatSignedPercent(Decimal.parse('2.55'), fractionDigits: 0),
      '+3%',
    );
  });

  test('formatPercent has no fraction digits', () {
    expect(formatPercent(0.6449), '64%');
    expect(formatPercent(0), '0%');
    expect(formatPercent(1), '100%');
  });
}
