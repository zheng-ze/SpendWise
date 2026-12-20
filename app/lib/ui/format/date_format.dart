import 'package:domain/domain.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:spendwise/ui/format/format_locale.dart';

final DateFormat _dayCaption = DateFormat('MMM yyyy EEE', formatLocale);
final DateFormat _monthLabel = DateFormat('MMM yyyy', formatLocale);
final DateFormat _yearLabel = DateFormat('yyyy', formatLocale);
final DateFormat _fullDay = DateFormat('d MMM yyyy', formatLocale);
final DateFormat _rangeDay = DateFormat('d MMM', formatLocale);
final DateFormat _weekdayDate = DateFormat('EEEE, d MMMM', formatLocale);
final DateFormat _weekdayFullDate = DateFormat(
  'EEEE, d MMMM yyyy',
  formatLocale,
);
final DateFormat _dayMonthLong = DateFormat('d MMMM', formatLocale);
final DateFormat _monthShort = DateFormat('MMM', formatLocale);
final DateFormat _monthFull = DateFormat('MMMM', formatLocale);
final DateFormat _monthFullYear = DateFormat('MMMM yyyy', formatLocale);
final DateFormat _monthInitial = DateFormat('MMMMM', formatLocale);

@immutable
class DayHeaderLabel {
  const DayHeaderLabel({required this.dayNumber, required this.caption});

  final String dayNumber;
  final String caption;
}

DayHeaderLabel formatDayHeader(DateTime day) {
  return DayHeaderLabel(
    dayNumber: '${day.day}',
    caption: _dayCaption.format(day),
  );
}

String formatMonthLabel(DateTime month) => _monthLabel.format(month);

String formatYearLabel(DateTime year) => _yearLabel.format(year);

String formatNextOccurrence(DateTime day) => 'Next: ${_fullDay.format(day)}';

String formatEntryDate(DateTime day) => _fullDay.format(day);

String formatWeekRange(DateRange window) {
  final lastIncluded = subtractDays(window.end, 1);
  return '${_rangeDay.format(window.start)} - ${_rangeDay.format(lastIncluded)}';
}

String formatWeekdayDate(DateTime day) => _weekdayDate.format(day);

String formatWeekdayFullDate(DateTime day) => _weekdayFullDate.format(day);

String formatDayMonthLong(DateTime day) => _dayMonthLong.format(day);

String formatDayMonthShort(DateTime day) => _rangeDay.format(day);

String formatMonthShort(DateTime day) => _monthShort.format(day);

String formatMonthName(DateTime day) => _monthFull.format(day);

String formatMonthNameYear(DateTime day) => _monthFullYear.format(day);

String formatMonthInitial(DateTime day) => _monthInitial.format(day);

String formatMonthCount(int months) =>
    months == 1 ? '1 month' : '$months months';
