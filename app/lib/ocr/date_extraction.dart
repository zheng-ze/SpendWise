import 'dart:ui' show PlatformDispatcher;

import 'package:characters/characters.dart';
import 'package:domain/domain.dart' show startOfDayUtc;
import 'package:ocr/ocr.dart';

const _monthFirstRegions = {'US', 'PH', 'PW', 'FM', 'CA'};

const _monthsInYear = 12;
const _twoDigitYearCenturyBase = 2000;
const _fullYearDigits = 4;

final _localeSeparator = RegExp('[_-]');
final _dateShapedPattern = RegExp(
  r'\b(\d{1,2})[/\-.](\d{1,2})[/\-.](\d{2}|\d{4})\b',
);

DateTime extractDate(
  RecognizedText text, {
  required DateTime now,
  String? locale,
}) {
  for (final line in text.lines) {
    final match = _dateShapedPattern.firstMatch(line.text);
    if (match == null) continue;

    final parsed = _resolveDate(match, locale);
    if (parsed != null) return parsed;
  }

  return startOfDayUtc(now);
}

DateTime? _resolveDate(RegExpMatch match, String? locale) {
  final first = int.tryParse(match[1] ?? '');
  final second = int.tryParse(match[2] ?? '');
  final year = _fullYear(match[3] ?? '');
  if (first == null || second == null || year == null) return null;

  int day;
  int month;
  if (first > _monthsInYear && second <= _monthsInYear) {
    day = first;
    month = second;
  } else if (second > _monthsInYear && first <= _monthsInYear) {
    day = second;
    month = first;
  } else if (first > _monthsInYear && second > _monthsInYear) {
    return null;
  } else if (_localeIsDayFirst(locale)) {
    day = first;
    month = second;
  } else {
    day = second;
    month = first;
  }

  final date = DateTime.utc(year, month, day);
  return date.month == month && date.day == day ? date : null;
}

int? _fullYear(String yearText) {
  final year = int.tryParse(yearText);
  final isFullYear = yearText.characters.length == _fullYearDigits;
  if (year == null || isFullYear) return year;
  return _twoDigitYearCenturyBase + year;
}

bool _localeIsDayFirst(String? locale) {
  final region = locale != null
      ? _regionOf(locale)
      : PlatformDispatcher.instance.locale.countryCode;
  return !_monthFirstRegions.contains(region);
}

String? _regionOf(String locale) {
  final parts = locale.split(_localeSeparator);
  return parts.skip(1).lastOrNull?.toUpperCase();
}
