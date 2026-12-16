import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ui/format/chart_value.dart';

Decimal d(String text) => Decimal.parse(text);

void main() {
  group('chartValue', () {
    test('converts an amount to a double', () {
      expect(chartValue(d('12.5')), 12.5);
    });
  });

  group('chartRatio', () {
    test('divides part by whole', () {
      expect(chartRatio(d('1'), d('4')), 0.25);
    });

    test('keeps a repeating ratio close to the exact value', () {
      expect(chartRatio(d('1'), d('3')), closeTo(1 / 3, 1e-9));
    });

    test('is zero when the whole is zero', () {
      expect(chartRatio(d('5'), Decimal.zero), 0);
    });
  });
}
