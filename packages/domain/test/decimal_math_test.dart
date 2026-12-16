import 'package:domain/domain.dart';
import 'package:test/test.dart';

Decimal d(String text) => Decimal.parse(text);

void main() {
  group('quotients', () {
    test('roundedQuotient rounds half away from zero', () {
      expect(roundedQuotient(d('5'), d('2')), BigInt.from(3));
      expect(roundedQuotient(d('-5'), d('2')), BigInt.from(-3));
      expect(roundedQuotient(d('10'), d('3')), BigInt.from(3));
    });

    test('floorQuotient rounds toward negative infinity', () {
      expect(floorQuotient(d('7'), d('2')), BigInt.from(3));
      expect(floorQuotient(d('-7'), d('2')), BigInt.from(-4));
    });

    test('ceilQuotient rounds toward positive infinity', () {
      expect(ceilQuotient(d('7'), d('2')), BigInt.from(4));
      expect(ceilQuotient(d('-7'), d('2')), BigInt.from(-3));
    });

    test('an infinite quotient is cut at a fixed scale', () {
      expect(floorQuotient(d('2'), d('3')), BigInt.zero);
      expect(ceilQuotient(d('2'), d('3')), BigInt.one);
    });

    test('scaledQuotient keeps the requested fraction digits', () {
      expect(scaledQuotient(d('2'), d('3'), scale: 4), d('0.6667'));
      expect(scaledQuotient(d('1'), d('4'), scale: 1), d('0.3'));
    });
  });
}
