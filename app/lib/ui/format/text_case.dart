import 'dart:ui' show Locale;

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
  return '${toUpperCaseFor(text[0], locale)}${text.substring(1)}';
}
