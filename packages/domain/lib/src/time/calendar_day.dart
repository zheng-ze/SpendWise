import 'package:domain/src/time/calendar_month.dart';

DateTime startOfDayUtc(DateTime date) =>
    DateTime.utc(date.year, date.month, date.day);

DateTime shiftMonthThenClampDayUtc(
  DateTime date,
  int months, {
  required int day,
}) {
  final shifted = DateTime.utc(date.year, date.month + months);
  final lastDay = daysInMonth(shifted);
  return DateTime.utc(
    shifted.year,
    shifted.month,
    day < lastDay ? day : lastDay,
  );
}

DateTime _utcFields(DateTime date) => DateTime.utc(
  date.year,
  date.month,
  date.day,
  date.hour,
  date.minute,
  date.second,
  date.millisecond,
  date.microsecond,
);

/// Moves [date] by whole calendar days in UTC, keeping its time of day. Unlike
/// `DateTime.add(Duration(days: n))` it never depends on the device's time zone.
DateTime addDays(DateTime date, int days) => DateTime.utc(
  date.year,
  date.month,
  date.day + days,
  date.hour,
  date.minute,
  date.second,
  date.millisecond,
  date.microsecond,
);

DateTime subtractDays(DateTime date, int days) => addDays(date, -days);

/// Whole days from [from] to [to], counted on their UTC fields.
int daysBetween(DateTime from, DateTime to) =>
    _utcFields(to).difference(_utcFields(from)).inDays;
