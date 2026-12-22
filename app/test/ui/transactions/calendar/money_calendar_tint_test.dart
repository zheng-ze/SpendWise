import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ui/theme/spendwise_colors.dart';
import 'package:spendwise/ui/transactions/calendar/money_calendar_cells.dart';
import 'package:spendwise/ui/transactions/calendar/money_calendar_tint.dart';

const Map<String, SpendWiseColors> _themes = {
  'light': SpendWiseColors.light,
  'dark': SpendWiseColors.dark,
};

void main() {
  for (final MapEntry(key: name, value: colors) in _themes.entries) {
    group('moneyCalendarTextColor in the $name theme', () {
      for (var level = 1; level <= spendIntensityLevels; level++) {
        test('meets AA contrast on spend level $level', () {
          final fill = Color.alphaBlend(
            spendTint(colors, level),
            colors.surface,
          );
          final color = moneyCalendarTextColor(
            colors: colors,
            spendLevel: level,
            semantic: colors.expense,
          );
          expect(
            contrastRatio(color, fill),
            greaterThanOrEqualTo(minimumTextContrast),
          );
        });
      }

      test('keeps a passing semantic color on an untinted cell', () {
        final color = moneyCalendarTextColor(
          colors: colors,
          spendLevel: 0,
          semantic: colors.expense,
        );
        expect(
          contrastRatio(color, colors.surface),
          greaterThanOrEqualTo(minimumTextContrast),
        );
      });

      test('falls back to the text color when the semantic color fails', () {
        final color = moneyCalendarTextColor(
          colors: colors,
          spendLevel: 0,
          semantic: colors.surface,
        );
        expect(color, colors.text);
      });
    });
  }
}
