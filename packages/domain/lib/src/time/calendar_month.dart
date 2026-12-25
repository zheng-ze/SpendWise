import 'package:domain/src/time/date_range.dart';

DateTime startOfMonthUtc(DateTime date) => DateTime.utc(date.year, date.month);

int daysInMonth(DateTime month) =>
    DateTime.utc(month.year, month.month + 1, 0).day;

DateRange yearWindow(DateTime year) =>
    DateRange(DateTime.utc(year.year), DateTime.utc(year.year + 1));

DateRange monthWindow(DateTime month) => DateRange(
  startOfMonthUtc(month),
  DateTime.utc(month.year, month.month + 1),
);
