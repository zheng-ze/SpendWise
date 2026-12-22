import 'package:material_ui/material_ui.dart';

import 'package:spendwise/settings/display_preferences.dart';
import 'package:spendwise/ui/format/color_hex.dart';
import 'package:spendwise/ui/theme/palette_colors.dart';
import 'package:spendwise/ui/theme/spendwise_colors.dart';

abstract final class CategoryPalette {
  static const _rampWeights = <double>[
    0,
    1 / 14,
    2 / 14,
    3 / 14,
    4 / 14,
    5 / 14,
    6 / 14,
    1 / 2,
  ];

  static const _contrastingMarks = <_CategoryMark>[
    _CategoryMark.groceries,
    _CategoryMark.supermarket,
    _CategoryMark.freshMarket,
    _CategoryMark.dining,
    _CategoryMark.transport,
    _CategoryMark.salary,
    _CategoryMark.fitness,
    _CategoryMark.housing,
  ];

  static final _savedMarks = <int, _CategoryMark>{
    greenSwatch.toARGB32(): _CategoryMark.groceries,
    orangeSwatch.toARGB32(): _CategoryMark.dining,
    indigoSwatch.toARGB32(): _CategoryMark.transport,
    defaultCategoryColor.toARGB32(): _CategoryMark.salary,
    lightGreenSwatch.toARGB32(): _CategoryMark.supermarket,
    tealSwatch.toARGB32(): _CategoryMark.freshMarket,
    purpleSwatch.toARGB32(): _CategoryMark.fitness,
    neutralSwatch.toARGB32(): _CategoryMark.housing,
  };

  static const double _lightMinimumLightness = 72 / 255;
  static const double _lightMaximumLightness = 130.5 / 255;
  static const double _darkMinimumLightness = 164 / 255;
  static const double _darkMaximumLightness = 199.5 / 255;

  static Color resolve({
    required String? savedHex,
    required int rank,
    required ChartColours mode,
    required SpendWiseColors colors,
  }) {
    return switch (mode) {
      ChartColours.categoryColours => savedColor(savedHex, colors),
      ChartColours.themeShades => _shade(rank, colors),
      ChartColours.contrasting =>
        _contrastingMarks[rank % _contrastingMarks.length].resolve(colors),
    };
  }

  static Color _shade(int rank, SpendWiseColors colors) {
    return Color.lerp(
          colors.action,
          colors.surface,
          _rampWeights[rank % _rampWeights.length],
        ) ??
        colors.action;
  }

  static Color savedColor(String? savedHex, SpendWiseColors colors) {
    final parsed = savedHex == null ? null : tryParseColorHex(savedHex);
    final mark = parsed == null ? null : _savedMarks[parsed.toARGB32()];
    if (mark != null) return mark.resolve(colors);

    final saved = parsed ?? colorHexFallback;

    final isDark =
        ThemeData.estimateBrightnessForColor(colors.surface) == Brightness.dark;
    final minimum = isDark ? _darkMinimumLightness : _lightMinimumLightness;
    final maximum = isDark ? _darkMaximumLightness : _lightMaximumLightness;
    final hsl = HSLColor.fromColor(saved);
    return hsl.withLightness(hsl.lightness.clamp(minimum, maximum)).toColor();
  }
}

enum _CategoryMark {
  groceries,
  supermarket,
  freshMarket,
  dining,
  transport,
  salary,
  fitness,
  housing;

  Color resolve(SpendWiseColors colors) => switch (this) {
    groceries => colors.groceries,
    supermarket => colors.supermarket,
    freshMarket => colors.freshMarket,
    dining => colors.dining,
    transport => colors.transport,
    salary => colors.salary,
    fitness => colors.fitness,
    housing => colors.housing,
  };
}
