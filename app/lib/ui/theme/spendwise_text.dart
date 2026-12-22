import 'package:material_ui/material_ui.dart';

import 'package:spendwise/ui/theme/spendwise_colors.dart';

const _amountFamily = 'InstrumentSans';
const _heroSize = 34.0;
const _heroLetterSpacing = -1.2;
const _headlineSize = 26.0;
const _headlineLetterSpacing = -0.7;
const _rowSize = 14.0;
const _rowLetterSpacing = -0.2;
const _smallSize = 12.0;
const _smallLetterSpacing = 0.0;
const _captionSize = 10.0;
const _titleSize = 14.0;
const _largeSize = 20.0;

TextStyle _amount(double size, FontWeight weight, double letterSpacing) {
  return const TextStyle().copyWith(
    fontFamily: _amountFamily,
    fontSize: size,
    fontWeight: weight,
    letterSpacing: letterSpacing,
    fontFeatures: const [FontFeature.tabularFigures()],
  );
}

class SpendWiseText extends ThemeExtension<SpendWiseText> {
  const new({
    required this.hero,
    required this.headline,
    required this.row,
    required this.small,
    required this.caption,
    required this.body,
    required this.title,
    required this.large,
  });

  static const FontWeight semibold = FontWeight.w600;
  static const FontWeight medium = FontWeight.w500;
  static const bodySize = 12.0;

  static final standard = SpendWiseText(
    hero: _amount(_heroSize, medium, _heroLetterSpacing),
    headline: _amount(_headlineSize, medium, _headlineLetterSpacing),
    row: _amount(_rowSize, semibold, _rowLetterSpacing),
    small: _amount(_smallSize, semibold, _smallLetterSpacing),
    caption: const TextStyle(fontSize: _captionSize),
    body: const TextStyle(fontSize: bodySize),
    title: const TextStyle(fontSize: _titleSize),
    large: const TextStyle(fontSize: _largeSize),
  );

  final TextStyle hero;
  final TextStyle headline;
  final TextStyle row;
  final TextStyle small;
  final TextStyle caption;
  final TextStyle body;
  final TextStyle title;
  final TextStyle large;

  @override
  SpendWiseText copyWith({
    TextStyle? hero,
    TextStyle? headline,
    TextStyle? row,
    TextStyle? small,
    TextStyle? caption,
    TextStyle? body,
    TextStyle? title,
    TextStyle? large,
  }) {
    return SpendWiseText(
      hero: hero ?? this.hero,
      headline: headline ?? this.headline,
      row: row ?? this.row,
      small: small ?? this.small,
      caption: caption ?? this.caption,
      body: body ?? this.body,
      title: title ?? this.title,
      large: large ?? this.large,
    );
  }

  @override
  SpendWiseText lerp(ThemeExtension<SpendWiseText>? other, double t) {
    if (other is! SpendWiseText) return this;
    TextStyle lerpStyle(TextStyle a, TextStyle b) =>
        TextStyle.lerp(a, b, t) ?? b;
    return SpendWiseText(
      hero: lerpStyle(hero, other.hero),
      headline: lerpStyle(headline, other.headline),
      row: lerpStyle(row, other.row),
      small: lerpStyle(small, other.small),
      caption: lerpStyle(caption, other.caption),
      body: lerpStyle(body, other.body),
      title: lerpStyle(title, other.title),
      large: lerpStyle(large, other.large),
    );
  }
}

extension SpendWiseThemeContext on BuildContext {
  SpendWiseColors get colors =>
      Theme.of(this).extension<SpendWiseColors>() ?? SpendWiseColors.light;

  TextStyle get baseBodyStyle =>
      Theme.of(this).textTheme.bodyMedium ?? const TextStyle();

  SpendWiseText get text =>
      Theme.of(this).extension<SpendWiseText>() ?? SpendWiseText.standard;
}
