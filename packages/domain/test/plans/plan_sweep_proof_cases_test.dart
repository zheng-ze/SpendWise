import 'package:domain/domain.dart';
import 'package:domain/src/plans/plan_sweep.dart';
import 'package:test/test.dart';

import '../generated/plan_sweep_cases.g.dart';

const _sourceID = '00000000-0000-4000-8000-000000000002';

DateTime _at(CaseDate date) =>
    DateTime.utc(date.$1, date.$2, date.$3, date.$4, date.$5);

List<DateTime> _dates(List<CaseDate> dates) => [
  for (final date in dates) _at(date),
];

RecurringPlan _plan(SweepCase sweepCase) {
  final endDate = sweepCase.endDate;
  return RecurringPlan(
    template: EntryTemplate(
      amount: Decimal.fromInt(-25),
      name: 'rent',
      sourceID: _sourceID,
    ),
    frequency: sweepCase.frequency,
    anchor: _at(sweepCase.anchor),
    endDate: endDate == null ? null : _at(endDate),
    lastResolvedDate: _at(sweepCase.cursor),
  );
}

typedef _Sweep =
    PlanSweep Function({
      required RecurringPlan plan,
      required DateTime now,
      required bool Function(Entry entry) isRecorded,
      required LedgerError? Function(Entry entry) record,
    });

typedef _Result = List<Object>;

class _Ledger {
  _Ledger(SweepCase sweepCase)
    : plan = _plan(sweepCase),
      recorded = {..._dates(sweepCase.recorded)},
      cursor = _at(sweepCase.cursor);

  RecurringPlan? plan;
  final Set<DateTime> recorded;
  DateTime cursor;

  _Result call(SweepCall sweepCall, _Sweep sweep) {
    final current = plan;
    if (current == null) return [<DateTime>[], <DateTime>[], 'gone', cursor];

    final added = <DateTime>[];
    final rejected = {..._dates(sweepCall.rejected)};
    final result = sweep(
      plan: current,
      now: _at(sweepCall.now),
      isRecorded: (entry) => recorded.contains(entry.date),
      record: (entry) {
        if (rejected.contains(entry.date)) return const ZeroAmount();
        recorded.add(entry.date);
        added.add(entry.date);
        return null;
      },
    );
    final failed = [for (final failure in result.failures) failure.occurrence];
    return [added, failed, _apply(result.outcome), cursor];
  }

  String _apply(PlanOutcome outcome) {
    switch (outcome) {
      case PlanRetired():
        plan = null;
        return 'retired';
      case PlanAdvanced(plan: final advanced):
        plan = advanced;
        cursor = advanced.lastResolvedDate;
        return 'advanced';
      case PlanUnchanged():
        return 'unchanged';
    }
  }
}

_Result _expected(SweepCall sweepCall) => [
  _dates(sweepCall.added),
  _dates(sweepCall.failed),
  sweepCall.outcome,
  _at(sweepCall.cursor),
];

bool _disagrees(SweepCase sweepCase, _Sweep sweep) {
  final ledger = _Ledger(sweepCase);
  return sweepCase.calls.any(
    (sweepCall) => !equals(
      _expected(sweepCall),
    ).matches(ledger.call(sweepCall, sweep), {}),
  );
}

void _expectCase(SweepCase sweepCase) {
  final ledger = _Ledger(sweepCase);
  for (final sweepCall in sweepCase.calls) {
    expect(ledger.call(sweepCall, sweepPlan), _expected(sweepCall));
  }
}

enum _Mutation {
  stopsAtTheFirstFailure,
  dropsFailures,
  movesTheCursorPastAFailure,
  movesTheCursorForARecordedDateAfterAFailure,
  leavesTheCursorAtTheLastOccurrence,
  ignoresRecordedEntries,
  neverRetires,
  retiresDespiteAFailure,
  checksTheEndDateOnTheOldPlan,
}

_Sweep _mutant(_Mutation? mutation) =>
    ({required plan, required now, required isRecorded, required record}) {
      final due = plan.occurrences(after: plan.lastResolvedDate, upTo: now);
      final failures = <PlanFailure>[];
      var cursor = plan.lastResolvedDate;

      for (final date in due) {
        final entry = plan.template.makeEntry(plan.id, date);
        final known =
            mutation != _Mutation.ignoresRecordedEntries && isRecorded(entry);
        final error = known ? null : record(entry);
        if (error != null) {
          failures.add(
            PlanFailure(planID: plan.id, occurrence: date, error: error),
          );
          if (mutation == _Mutation.stopsAtTheFirstFailure) break;
          continue;
        }
        final moves = switch (mutation) {
          _Mutation.movesTheCursorPastAFailure => true,
          _Mutation.movesTheCursorForARecordedDateAfterAFailure =>
            known || failures.isEmpty,
          _Mutation.stopsAtTheFirstFailure ||
          _Mutation.dropsFailures ||
          _Mutation.leavesTheCursorAtTheLastOccurrence ||
          _Mutation.ignoresRecordedEntries ||
          _Mutation.neverRetires ||
          _Mutation.retiresDespiteAFailure ||
          _Mutation.checksTheEndDateOnTheOldPlan ||
          null => failures.isEmpty,
        };
        if (moves) cursor = date;
      }

      final keepsCursor =
          failures.isNotEmpty ||
          mutation == _Mutation.leavesTheCursorAtTheLastOccurrence;
      final advanced = plan.resolvedAt(keepsCursor ? cursor : now);
      final end = plan.endDate;
      final retired = switch (mutation) {
        _Mutation.neverRetires => false,
        _Mutation.retiresDespiteAFailure =>
          end != null && !end.isAfter(startOfDayUtc(now)),
        _Mutation.checksTheEndDateOnTheOldPlan => plan.isExhausted(asOf: now),
        _Mutation.stopsAtTheFirstFailure ||
        _Mutation.dropsFailures ||
        _Mutation.movesTheCursorPastAFailure ||
        _Mutation.movesTheCursorForARecordedDateAfterAFailure ||
        _Mutation.leavesTheCursorAtTheLastOccurrence ||
        _Mutation.ignoresRecordedEntries ||
        null => advanced.isExhausted(asOf: now),
      };
      final reported = mutation == _Mutation.dropsFailures
          ? <PlanFailure>[]
          : failures;

      if (retired) return (failures: reported, outcome: const PlanRetired());
      if (due.isEmpty) {
        return (failures: reported, outcome: const PlanUnchanged());
      }
      return (failures: reported, outcome: PlanAdvanced(advanced));
    };

void main() {
  group('proof cases', () {
    for (final sweepCase in sweepCases) {
      test(sweepCase.name, () => _expectCase(sweepCase));
    }
  });

  test('the unmutated copy of the sweep agrees with every case', () {
    final sweep = _mutant(null);

    final caught = sweepCases.where(
      (sweepCase) => _disagrees(sweepCase, sweep),
    );

    expect(caught, isEmpty);
  });

  group('the proof cases catch a sweep that', () {
    for (final mutation in _Mutation.values) {
      test(mutation.name, () {
        final sweep = _mutant(mutation);

        final caught = sweepCases.where(
          (sweepCase) => _disagrees(sweepCase, sweep),
        );

        expect(caught, isNotEmpty);
      });
    }
  });
}
