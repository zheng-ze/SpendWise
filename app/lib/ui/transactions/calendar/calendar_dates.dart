import 'package:domain/domain.dart';

import 'package:spendwise/ui/format/date_format.dart';

const _daysPerWeek = 7;
const _todaySemantics = 'today';
const _recordedSemantics = 'has recorded entries';
const _planSemantics = 'has a plan due';
const _semanticsSeparator = ', ';

String calendarDaySemanticsLabel(
  DateTime day, {
  required bool isToday,
  required bool isRecorded,
  required bool isPlan,
}) {
  final parts = [
    formatWeekdayFullDate(day),
    if (isToday) _todaySemantics,
    if (isRecorded) _recordedSemantics,
    if (isPlan) _planSemantics,
  ];
  return parts.join(_semanticsSeparator);
}

List<List<DateTime?>> mondayStartWeeks(DateTime month) {
  final first = startOfMonthUtc(month);
  final leadingBlanks = first.weekday - DateTime.monday;
  final cellCount = leadingBlanks + daysInMonth(month);
  final weekCount = (cellCount / _daysPerWeek).ceil();
  final cells = List<DateTime?>.generate(weekCount * _daysPerWeek, (index) {
    final dayOffset = index - leadingBlanks;
    final isInMonth = dayOffset >= 0 && dayOffset < daysInMonth(month);
    return isInMonth
        ? DateTime.utc(first.year, first.month, dayOffset + 1)
        : null;
  });
  return List<List<DateTime?>>.generate(
    weekCount,
    (week) => cells.sublist(week * _daysPerWeek, (week + 1) * _daysPerWeek),
  );
}

DateTime defaultCalendarDay(DateTime month, DateTime today) {
  final day = startOfDayUtc(today);
  return _isInMonth(month, day) ? day : startOfMonthUtc(month);
}

DateTime selectedCalendarDay(
  DateTime month,
  DateTime today,
  DateTime? selectedDay,
) {
  if (selectedDay == null) return defaultCalendarDay(month, today);
  final day = startOfDayUtc(selectedDay);
  return _isInMonth(month, day) ? day : defaultCalendarDay(month, today);
}

bool _isInMonth(DateTime month, DateTime day) =>
    day.year == month.year && day.month == month.month;
