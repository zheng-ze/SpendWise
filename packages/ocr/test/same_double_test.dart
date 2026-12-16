import 'package:ocr/ocr.dart';
import 'package:test/test.dart';

void main() {
  group('sameDouble', () {
    test('equal values match', () {
      expect(sameDouble(1.5, 1.5), isTrue);
    });

    test('different values differ', () {
      expect(sameDouble(1.5, 2.5), isFalse);
    });

    test('two nulls match', () {
      expect(sameDouble(null, null), isTrue);
    });

    test('a null and a value differ in either order', () {
      expect(sameDouble(null, 1), isFalse);
      expect(sameDouble(1, null), isFalse);
    });
  });
}
