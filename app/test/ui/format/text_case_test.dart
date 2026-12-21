import 'dart:ui' show Locale;

import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ui/format/text_case.dart';

const _english = Locale('en');
const _turkish = Locale('tr');
const _azeri = Locale('az', 'AZ');

void main() {
  group('toUpperCaseFor', () {
    test('upper-cases with the default rules outside Turkic locales', () {
      expect(toUpperCaseFor('wifi', _english), 'WIFI');
    });

    test('maps lowercase i to dotted capital I in Turkish', () {
      expect(toUpperCaseFor('wifi', _turkish), 'WİFİ');
    });

    test('maps lowercase i to dotted capital I in Azeri', () {
      expect(toUpperCaseFor('izmir', _azeri), 'İZMİR');
    });

    test('keeps dotless lowercase i as plain capital I in Turkish', () {
      expect(toUpperCaseFor('ışık', _turkish), 'IŞIK');
    });
  });

  group('capitalizeFirstFor', () {
    test('returns empty text unchanged', () {
      expect(capitalizeFirstFor('', _english), '');
    });

    test('capitalizes only the first character', () {
      expect(capitalizeFirstFor('credit card', _english), 'Credit card');
    });

    test('keeps a combining accent with its base character', () {
      expect(capitalizeFirstFor('e\u0301cole', _english), 'E\u0301cole');
    });

    test('keeps an emoji whole', () {
      expect(capitalizeFirstFor('\u{1F4B3} card', _english), '\u{1F4B3} card');
    });

    test('uses the locale rules for the first character', () {
      expect(capitalizeFirstFor('istanbul', _turkish), 'İstanbul');
    });
  });
}
