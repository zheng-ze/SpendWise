enum RecurrenceFrequency {
  weekly(0),
  biweekly(1),
  monthly(2),
  quarterly(3),
  yearly(4);

  const RecurrenceFrequency(this.code);

  final int code;

  static RecurrenceFrequency fromCode(int code) {
    return switch (code) {
      0 => weekly,
      1 => biweekly,
      2 => monthly,
      3 => quarterly,
      4 => yearly,
      _ => throw ArgumentError.value(
        code,
        'code',
        'Unknown RecurrenceFrequency',
      ),
    };
  }

  // MARK: - Stepping

  DateTime stepFrom(DateTime anchor, int stepCount) {
    return switch (this) {
      weekly => anchor.add(Duration(days: _daysPerWeek * stepCount)),
      biweekly => anchor.add(Duration(days: 2 * _daysPerWeek * stepCount)),
      monthly => _addMonths(anchor, stepCount),
      quarterly => _addMonths(anchor, _monthsPerQuarter * stepCount),
      yearly => _addMonths(anchor, _monthsPerYear * stepCount),
    };
  }

  /// A step count at or before the first step dated on or after [date], so a
  /// forward scan from it never skips an occurrence.
  int stepCountBefore(DateTime anchor, DateTime date) {
    if (!date.isAfter(anchor)) return 0;

    final estimate = switch (this) {
      weekly => date.difference(anchor).inDays ~/ _daysPerWeek,
      biweekly => date.difference(anchor).inDays ~/ (2 * _daysPerWeek),
      monthly => _monthsBetween(anchor, date),
      quarterly => _monthsBetween(anchor, date) ~/ _monthsPerQuarter,
      yearly => _monthsBetween(anchor, date) ~/ _monthsPerYear,
    };
    return estimate > 0 ? estimate - 1 : 0;
  }
}

const _daysPerWeek = 7;
const _monthsPerQuarter = 3;
const _monthsPerYear = 12;

// MARK: - Month arithmetic

int _monthsBetween(DateTime from, DateTime to) =>
    (to.year - from.year) * _monthsPerYear + to.month - from.month;

DateTime _addMonths(DateTime anchor, int months) {
  final rawMonth = anchor.month - 1 + months;
  // Euclidean division; ~/ rounds toward zero.
  final year =
      anchor.year +
      (rawMonth >= 0
          ? rawMonth ~/ _monthsPerYear
          : (rawMonth - _monthsPerYear + 1) ~/ _monthsPerYear);
  final month = rawMonth % _monthsPerYear + 1;

  // DateTime overflows into the next month; clamp the day.
  final lastDay = DateTime.utc(year, month + 1, 0).day;
  final day = anchor.day < lastDay ? anchor.day : lastDay;

  return anchor.isUtc
      ? DateTime.utc(
          year,
          month,
          day,
          anchor.hour,
          anchor.minute,
          anchor.second,
          anchor.millisecond,
          anchor.microsecond,
        )
      : DateTime(
          year,
          month,
          day,
          anchor.hour,
          anchor.minute,
          anchor.second,
          anchor.millisecond,
          anchor.microsecond,
        );
}
