import 'package:domain/domain.dart';
import 'package:test/test.dart';

import '../generated/recurrence_cases.g.dart';

const _sourceID = '00000000-0000-4000-8000-000000000002';
const _overshoot = 2;

DateTime _at(CaseDate date) =>
    DateTime.utc(date.$1, date.$2, date.$3, date.$4, date.$5);

DateTime? _date(CaseDate? date) => date == null ? null : _at(date);

List<DateTime> _dates(List<CaseDate> dates) => [
  for (final date in dates) _at(date),
];

RecurringPlan _plan(
  RecurrenceFrequency frequency,
  CaseDate anchor,
  CaseDate? endDate,
) => RecurringPlan(
  template: EntryTemplate(
    amount: Decimal.fromInt(-25),
    name: 'rent',
    sourceID: _sourceID,
  ),
  frequency: frequency,
  anchor: _at(anchor),
  endDate: _date(endDate),
  lastResolvedDate: _at(anchor),
);

typedef _Next = DateTime? Function(NextCase nextCase);
typedef _Occurrences = List<DateTime> Function(OccurrenceCase occurrenceCase);
typedef _Step = DateTime Function(int stepCount);

DateTime? _next(NextCase nextCase) => _plan(
  nextCase.frequency,
  nextCase.anchor,
  nextCase.endDate,
).nextOccurrence(onOrAfter: _at(nextCase.onOrAfter));

List<DateTime> _occurrences(OccurrenceCase occurrenceCase) => _plan(
  occurrenceCase.frequency,
  occurrenceCase.anchor,
  occurrenceCase.endDate,
).occurrences(after: _at(occurrenceCase.after), upTo: _at(occurrenceCase.upTo));

int _overshot(RecurrenceFrequency frequency, DateTime anchor, DateTime date) {
  final count = frequency.stepCountBefore(anchor, date);
  return count == 0 ? 0 : count + _overshoot;
}

_Step _fromAnchor(RecurrenceFrequency frequency, DateTime anchor) =>
    (stepCount) => frequency.stepFrom(anchor, stepCount);

_Step _chained(RecurrenceFrequency frequency, DateTime anchor) => (stepCount) {
  var date = anchor;
  for (var i = 0; i < stepCount; i++) {
    date = frequency.stepFrom(date, 1);
  }
  return date;
};

DateTime? _firstFrom(
  _Step step,
  int first,
  DateTime reference,
  DateTime? endDate,
) {
  for (var stepCount = first; ; stepCount++) {
    final date = step(stepCount);
    if (endDate != null && date.isAfter(endDate)) return null;
    if (!date.isBefore(reference)) return date;
  }
}

List<DateTime> _between(
  _Step step,
  int first,
  DateTime after,
  DateTime ceiling,
) {
  final dates = <DateTime>[];
  for (var stepCount = first; ; stepCount++) {
    final date = step(stepCount);
    if (date.isAfter(ceiling)) return dates;
    if (date.isAfter(after)) dates.add(date);
  }
}

DateTime? _overshootingNext(NextCase nextCase) {
  final anchor = _at(nextCase.anchor);
  final reference = startOfDayUtc(_at(nextCase.onOrAfter));
  return _firstFrom(
    _fromAnchor(nextCase.frequency, anchor),
    _overshot(nextCase.frequency, anchor, reference),
    reference,
    _date(nextCase.endDate),
  );
}

DateTime? _chainedNext(NextCase nextCase) => _firstFrom(
  _chained(nextCase.frequency, _at(nextCase.anchor)),
  0,
  startOfDayUtc(_at(nextCase.onOrAfter)),
  _date(nextCase.endDate),
);

DateTime? _rawReferenceNext(NextCase nextCase) {
  final anchor = _at(nextCase.anchor);
  final reference = _at(nextCase.onOrAfter);
  return _firstFrom(
    _fromAnchor(nextCase.frequency, anchor),
    nextCase.frequency.stepCountBefore(anchor, reference),
    reference,
    _date(nextCase.endDate),
  );
}

DateTime _ceiling(OccurrenceCase occurrenceCase) {
  final upTo = startOfDayUtc(_at(occurrenceCase.upTo));
  final endDate = _date(occurrenceCase.endDate);
  return endDate == null || upTo.isBefore(endDate) ? upTo : endDate;
}

List<DateTime> _overshootingOccurrences(OccurrenceCase occurrenceCase) {
  final anchor = _at(occurrenceCase.anchor);
  final after = startOfDayUtc(_at(occurrenceCase.after));
  return _between(
    _fromAnchor(occurrenceCase.frequency, anchor),
    _overshot(occurrenceCase.frequency, anchor, after),
    after,
    _ceiling(occurrenceCase),
  );
}

List<DateTime> _chainedOccurrences(OccurrenceCase occurrenceCase) => _between(
  _chained(occurrenceCase.frequency, _at(occurrenceCase.anchor)),
  0,
  startOfDayUtc(_at(occurrenceCase.after)),
  _ceiling(occurrenceCase),
);

bool _nextDisagrees(NextCase nextCase, _Next next) =>
    next(nextCase) != _date(nextCase.next);

bool _occurrencesDisagree(
  OccurrenceCase occurrenceCase,
  _Occurrences occurrences,
) => !equals(
  _dates(occurrenceCase.dates),
).matches(occurrences(occurrenceCase), {});

void _expectStep(StepCase stepCase) {
  final anchor = _at(stepCase.anchor);
  final date = _at(stepCase.date);

  expect(stepCase.frequency.stepFrom(anchor, stepCase.stepCount), date);
  expect(
    stepCase.frequency.stepCountBefore(anchor, date),
    stepCase.countBefore,
  );
}

void main() {
  group('proof cases', () {
    for (final stepCase in stepCases) {
      test(stepCase.name, () => _expectStep(stepCase));
    }
    for (final nextCase in nextCases) {
      test('next: ${nextCase.name}', () {
        expect(_next(nextCase), _date(nextCase.next));
      });
    }
    for (final occurrenceCase in occurrenceCases) {
      test('occurrences: ${occurrenceCase.name}', () {
        expect(_occurrences(occurrenceCase), _dates(occurrenceCase.dates));
      });
    }
  });

  group('the proof cases catch', () {
    for (final (name, next) in <(String, _Next)>[
      ('an estimate that overshoots', _overshootingNext),
      ('clamping carried between occurrences', _chainedNext),
      ('a reference with its time of day', _rawReferenceNext),
    ]) {
      test('$name in nextOccurrence', () {
        final caught = nextCases.where(
          (nextCase) => _nextDisagrees(nextCase, next),
        );

        expect(caught, isNotEmpty);
      });
    }

    for (final (name, occurrences) in <(String, _Occurrences)>[
      ('an estimate that overshoots', _overshootingOccurrences),
      ('clamping carried between occurrences', _chainedOccurrences),
    ]) {
      test('$name in occurrences', () {
        final caught = occurrenceCases.where(
          (occurrenceCase) => _occurrencesDisagree(occurrenceCase, occurrences),
        );

        expect(caught, isNotEmpty);
      });
    }
  });
}
