import 'package:domain/domain.dart';
import 'package:test/test.dart';

void main() {
  group('nullableText', () {
    test('prints a value', () {
      expect(nullableText(12), '12');
    });

    test('prints null as null', () {
      expect(nullableText(null), nullText);
    });
  });
}
