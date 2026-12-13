import 'package:domain/domain.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

// MARK: - Constants
final DateFormat _dayCaption = DateFormat('MMM yyyy EEE');
final DateFormat _monthLabel = DateFormat('MMM yyyy');
final DateFormat _yearLabel = DateFormat('yyyy');
final DateFormat _fullDay = DateFormat('d MMM yyyy');
final DateFormat _rangeDay = DateFormat('d MMM');
final DateFormat _weekdayDate = DateFormat('EEEE, d MMMM');
final DateFormat _weekdayFullDate = DateFormat('EEEE, d MMMM yyyy');
final DateFormat _dayMonthLong = DateFormat('d MMMM');
final DateFormat _monthShort = DateFormat('MMM');
final DateFormat _monthFull = DateFormat('MMMM');
final DateFormat _monthFullYear = DateFormat('MMMM yyyy');
final DateFormat _monthInitial = DateFormat('MMMMM');

const _exclusiveEndStepBack = Duration(days: 1);

// MARK: - DayHeaderLabel
@immutable
class DayHeaderLabel {
  const DayHeaderLabel({required this.dayNumber, required this.caption});

  final String dayNumber;
  final String caption;
}

// MARK: - Helpers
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
  final lastIncluded = window.end.subtract(_exclusiveEndStepBack);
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
