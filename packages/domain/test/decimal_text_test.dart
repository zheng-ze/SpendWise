import 'package:domain/domain.dart';
import 'package:test/test.dart';

void main() {
  group('decimalText', () {
    test('prints the unrounded value', () {
      expect(decimalText(Decimal.parse('12.50')), '12.5');
    });

    test('prints null as null', () {
      expect(decimalText(null), 'null');
    });
  });
}
