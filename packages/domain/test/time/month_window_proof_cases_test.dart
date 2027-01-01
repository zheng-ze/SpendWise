import 'package:domain/domain.dart';
import 'package:test/test.dart';

import '../generated/month_window_cases.g.dart';

typedef _Window = DateRange Function(DateTime date);
typedef _Contains = bool Function(DateRange window, DateTime date);

DateTime _instant(CaseInstant value) => DateTime.utc(
  value.year,
  value.month,
  value.day,
  0,
  0,
  0,
  0,
  value.microsecond,
);

bool _contains(DateRange window, DateTime date) => window.contains(date);

bool _containsTheEnd(DateRange window, DateTime date) =>
    !date.isBefore(window.start) && !date.isAfter(window.end);

DateRange _decemberStaysInItsYear(DateTime date) => DateRange(
  startOfMonthUtc(date),
  DateTime.utc(date.year, date.month % DateTime.monthsPerYear + 1),
);

DateRange _endsAsTheLastDayStarts(DateTime date) => DateRange(
  startOfMonthUtc(date),
  DateTime.utc(date.year, date.month + 1, 0),
);

DateRange _expectedWindow(MonthWindowCase monthCase) =>
    DateRange(_instant(monthCase.start), _instant(monthCase.end));

bool _matches(MonthWindowCase monthCase, _Window window, _Contains contains) {
  final actual = window(_instant(monthCase.date));
  return actual == _expectedWindow(monthCase) &&
      monthCase.probes.every(
        (probe) => contains(actual, _instant(probe.at)) == probe.contained,
      );
}

void _expectCase(MonthWindowCase monthCase) {
  final window = monthWindow(_instant(monthCase.date));

  expect(window, _expectedWindow(monthCase));
  for (final probe in monthCase.probes) {
    final at = _instant(probe.at);
    expect(window.contains(at), probe.contained, reason: '$at');
  }
}

void main() {
  group('proof cases', () {
    for (final monthCase in monthWindowCases) {
      test(monthCase.name, () => _expectCase(monthCase));
    }
  });

  group('the proof cases catch', () {
    for (final (name, window, contains) in <(String, _Window, _Contains)>[
      ('December staying in its year', _decemberStaysInItsYear, _contains),
      ('an end that is contained', monthWindow, _containsTheEnd),
      ('an end as the last day starts', _endsAsTheLastDayStarts, _contains),
    ]) {
      test(name, () {
        final caught = monthWindowCases.where(
          (monthCase) => !_matches(monthCase, window, contains),
        );

        expect(caught, isNotEmpty);
      });
    }
  });
}
