import 'package:flutter_test/flutter_test.dart';
import 'package:ocr/ocr.dart';
import 'package:spendwise/ocr/date_extraction.dart';

RecognizedText textOf(List<String> lines) {
  return RecognizedText(
    lines.map((line) => RecognizedLine(text: line)).toList(),
  );
}

void main() {
  test('impossibleDayFallsBackToToday', () {
    final today = DateTime.utc(2025, 1, 1);

    for (final raw in ['31/04/2024', '31/02/2024', '30/02/2024']) {
      final result = extractDate(textOf([raw]), locale: 'en_GB', now: today);

      expect(result, today, reason: raw);
    }
  });

  test('numberOverTwelveResolvesDayRegardlessOfLocale', () {
    final text = textOf(['Store', '13/04/25', 'TOTAL 9.00']);

    final result = extractDate(
      text,
      locale: 'en_US',
      now: DateTime.utc(2026, 1, 20),
    );

    expect(result, DateTime.utc(2025, 4, 13));
  });

  test('numberOverTwelveResolvesDayEvenUnderDayFirstLocale', () {
    final text = textOf(['Store', '04/13/25', 'TOTAL 9.00']);

    final result = extractDate(
      text,
      locale: 'en_GB',
      now: DateTime.utc(2026, 1, 20),
    );

    expect(result, DateTime.utc(2025, 4, 13));
  });

  test('bothNumbersAmbiguousFallsBackToUsLocaleMonthFirst', () {
    final text = textOf(['Store', '03/04/25', 'TOTAL 9.00']);

    final result = extractDate(
      text,
      locale: 'en_US',
      now: DateTime.utc(2026, 1, 20),
    );

    expect(result, DateTime.utc(2025, 3, 4));
  });

  test('bothNumbersAmbiguousFallsBackToGbLocaleDayFirst', () {
    final text = textOf(['Store', '03/04/25', 'TOTAL 9.00']);

    final result = extractDate(
      text,
      locale: 'en_GB',
      now: DateTime.utc(2026, 1, 20),
    );

    expect(result, DateTime.utc(2025, 4, 3));
  });

  test('noDateShapedTextDefaultsToNow', () {
    final text = textOf(['Store', 'No date here', 'TOTAL 9.00']);
    final fixedNow = DateTime.utc(2026, 8, 22, 14, 30);

    final result = extractDate(text, now: fixedNow);

    expect(result, DateTime.utc(2026, 8, 22));
  });
}
