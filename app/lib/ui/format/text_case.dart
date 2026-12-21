import 'dart:ui' show Locale;

import 'package:characters/characters.dart';

const _turkicLanguages = {'tr', 'az'};
const _lowerI = 'i';
const _dottedUpperI = 'İ';

String toUpperCaseFor(String text, Locale locale) {
  if (!_turkicLanguages.contains(locale.languageCode)) {
    return text.toUpperCase();
  }
  return text.replaceAll(_lowerI, _dottedUpperI).toUpperCase();
}

String capitalizeFirstFor(String text, Locale locale) {
  if (text.isEmpty) return text;
  final characters = text.characters;
  final first = toUpperCaseFor(characters.take(1).string, locale);
  return '$first${characters.skip(1)}';
}
