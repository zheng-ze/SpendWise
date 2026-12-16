import 'dart:ui' show PlatformDispatcher;

import 'package:domain/domain.dart' show startOfDayUtc;
import 'package:ocr/ocr.dart';

// MARK: - Constants

const _monthFirstRegions = {'US', 'PH', 'PW', 'FM', 'CA'};

const _monthsInYear = 12;
const _twoDigitYearCenturyBase = 2000;

final _dateShapedPattern = RegExp(
  r'\b(\d{1,2})[/\-.](\d{1,2})[/\-.](\d{2}|\d{4})\b',
);

// MARK: - Extraction

DateTime extractDate(
  RecognizedText text, {
  String? locale,
  required DateTime now,
}) {
  for (final line in text.lines) {
    final match = _dateShapedPattern.firstMatch(line.text);
    if (match == null) continue;

    final parsed = _resolveDate(match, locale);
    if (parsed != null) return parsed;
  }

  return startOfDayUtc(now);
}

// MARK: - Resolution

DateTime? _resolveDate(RegExpMatch match, String? locale) {
  final first = int.tryParse(match.group(1)!);
  final second = int.tryParse(match.group(2)!);
  final year = _fullYear(match.group(3)!);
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
  if (year == null || yearText.length == 4) return year;
  return _twoDigitYearCenturyBase + year;
}

// MARK: - Locale

bool _localeIsDayFirst(String? locale) {
  final region = locale != null
      ? _regionOf(locale)
      : PlatformDispatcher.instance.locale.countryCode;
  return !_monthFirstRegions.contains(region);
}

String? _regionOf(String locale) {
  final parts = locale.split(RegExp('[_-]'));
  return parts.length > 1 ? parts.last.toUpperCase() : null;
}
