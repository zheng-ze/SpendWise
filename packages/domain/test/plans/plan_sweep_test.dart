import 'package:domain/domain.dart';
import 'package:domain/src/plans/plan_sweep.dart';
import 'package:test/test.dart';

const _sourceID = '00000000-0000-4000-8000-000000000002';

RecurringPlan _plan({DateTime? endDate}) => RecurringPlan(
  template: EntryTemplate(
    amount: Decimal.fromInt(-25),
    name: 'rent',
    sourceID: _sourceID,
  ),
  frequency: RecurrenceFrequency.monthly,
  anchor: DateTime.utc(2027),
  endDate: endDate,
  lastResolvedDate: DateTime.utc(2026, 12, 31),
);

PlanSweep _sweep(
  RecurringPlan plan,
  DateTime now, {
  Set<DateTime> recorded = const {},
  Set<DateTime> rejected = const {},
  List<DateTime>? added,
}) => sweepPlan(
  plan: plan,
  now: now,
  isRecorded: (entry) => recorded.contains(entry.date),
  record: (entry) {
    if (rejected.contains(entry.date)) return const ZeroAmount();
    added?.add(entry.date);
    return null;
  },
);

DateTime? _cursor(PlanSweep sweep) => switch (sweep.outcome) {
  PlanAdvanced(:final plan) => plan.lastResolvedDate,
  PlanRetired() || PlanUnchanged() => null,
};

void main() {
  test('a failure holds the cursor and later dates are still recorded', () {
    final added = <DateTime>[];
    final sweep = _sweep(
      _plan(),
      DateTime.utc(2027, 3),
      rejected: {DateTime.utc(2027, 2)},
      added: added,
    );

    expect(added, [DateTime.utc(2027), DateTime.utc(2027, 3)]);
    expect(
      [for (final failure in sweep.failures) failure.occurrence],
      [DateTime.utc(2027, 2)],
    );
    expect(_cursor(sweep), DateTime.utc(2027));
  });

  test('a recorded occurrence is not recorded again', () {
    final added = <DateTime>[];
    final sweep = _sweep(
      _plan(),
      DateTime.utc(2027, 2, 15),
      recorded: {DateTime.utc(2027)},
      added: added,
    );

    expect(added, [DateTime.utc(2027, 2)]);
    expect(_cursor(sweep), DateTime.utc(2027, 2, 15));
  });

  test('a plan is retired once its end date is covered', () {
    final sweep = _sweep(
      _plan(endDate: DateTime.utc(2027, 2)),
      DateTime.utc(2027, 2),
    );

    expect(sweep.outcome, isA<PlanRetired>());
  });

  test('nothing due leaves the plan unchanged', () {
    final sweep = _sweep(_plan(), DateTime.utc(2026, 12));

    expect(sweep.outcome, isA<PlanUnchanged>());
  });
}
