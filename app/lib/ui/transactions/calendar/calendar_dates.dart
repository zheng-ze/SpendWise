import 'package:domain/domain.dart';

const _daysPerWeek = 7;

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
