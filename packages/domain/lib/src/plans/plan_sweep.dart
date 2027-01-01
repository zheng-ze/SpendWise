import 'package:domain/src/entries/entry.dart';
import 'package:domain/src/ledger_error.dart';
import 'package:domain/src/plans/plan_failure.dart';
import 'package:domain/src/plans/recurring_plan.dart';

sealed class PlanOutcome {
  const PlanOutcome();
}

final class PlanRetired extends PlanOutcome {
  const PlanRetired();
}

final class PlanAdvanced extends PlanOutcome {
  const PlanAdvanced(this.plan);

  final RecurringPlan plan;
}

final class PlanUnchanged extends PlanOutcome {
  const PlanUnchanged();
}

typedef PlanSweep = ({List<PlanFailure> failures, PlanOutcome outcome});

PlanSweep sweepPlan({
  required RecurringPlan plan,
  required DateTime now,
  required bool Function(Entry entry) isRecorded,
  required LedgerError? Function(Entry entry) record,
}) {
  final due = plan.occurrences(after: plan.lastResolvedDate, upTo: now);
  final failures = <PlanFailure>[];
  var cursor = plan.lastResolvedDate;

  for (final date in due) {
    final entry = plan.template.makeEntry(plan.id, date);
    final error = isRecorded(entry) ? null : record(entry);
    if (error != null) {
      failures.add(
        PlanFailure(planID: plan.id, occurrence: date, error: error),
      );
      continue;
    }
    if (failures.isEmpty) cursor = date;
  }

  final advanced = plan.resolvedAt(failures.isEmpty ? now : cursor);
  if (advanced.isExhausted(asOf: now)) {
    return (failures: failures, outcome: const PlanRetired());
  }
  if (due.isEmpty) return (failures: failures, outcome: const PlanUnchanged());
  return (failures: failures, outcome: PlanAdvanced(advanced));
}
