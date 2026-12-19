part of 'mappers.dart';

DateTime dayFromMillis(int millis) =>
    startOfDayUtc(DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true));

int millisFromDay(DateTime date) => date.millisecondsSinceEpoch;
