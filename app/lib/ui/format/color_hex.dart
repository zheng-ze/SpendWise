import 'package:material_ui/material_ui.dart';

import 'package:spendwise/ui/theme/palette_colors.dart';

const Color colorHexFallback = neutralSwatch;

final RegExp _sixDigitHex = RegExp(r'^#?([0-9a-fA-F]{6})$');

const _opaqueAlphaBits = 0xFF000000;

const _greenChannelScale = 0x100;

const _redChannelScale = 0x10000;

const _channelMax = 255;

const _hexRadix = 16;

const _hexDigitCount = 6;

Color parseColorHex(String hex) => tryParseColorHex(hex) ?? colorHexFallback;

Color? tryParseColorHex(String hex) {
  final match = _sixDigitHex.firstMatch(hex.trim());
  if (match == null) return null;

  final rgb = int.tryParse(match[1] ?? '', radix: _hexRadix);
  if (rgb == null) return null;

  return Color(_opaqueAlphaBits | rgb);
}

String toColorHex(Color color) {
  int channel(double value) =>
      (value * _channelMax).round().clamp(0, _channelMax);

  final rgb =
      channel(color.r) * _redChannelScale +
      channel(color.g) * _greenChannelScale +
      channel(color.b);
  return '#${rgb.toRadixString(_hexRadix).toUpperCase().padLeft(_hexDigitCount, '0')}';
}
