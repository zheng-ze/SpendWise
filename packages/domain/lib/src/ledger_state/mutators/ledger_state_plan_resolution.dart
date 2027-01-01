part of '../ledger_state.dart';

extension LedgerStatePlanResolution on LedgerState {
  PlanResolution _resolvePlans(DateTime now) {
    final changes = <LedgerChange>[];
    final failures = <PlanFailure>[];

    for (final plan in _plansByID) {
      final sweep = sweepPlan(
        plan: plan,
        now: now,
        isRecorded: (entry) => _isRecorded(entry.id),
        record: (entry) => _recordOccurrence(entry, changes),
      );
      for (final (:occurrence, :error) in sweep.failures) {
        failures.add(
          PlanFailure(planID: plan.id, occurrence: occurrence, error: error),
        );
      }
      _applyOutcome(plan.id, sweep.outcome, changes);
    }

    return _checkedResolution(
      PlanResolution(changes: changes, failures: failures),
    );
  }

  LedgerError? _recordOccurrence(Entry entry, List<LedgerChange> changes) {
    try {
      final stored = _validated(entry);
      _entries[stored.id] = stored;
      changes.add(UpsertEntry(stored));
      return null;
    } on LedgerError catch (error) {
      return error;
    }
  }

  void _applyOutcome(
    String planID,
    PlanOutcome outcome,
    List<LedgerChange> changes,
  ) {
    switch (outcome) {
      case PlanRetired():
        _plans.remove(planID);
        changes.add(DeletePlan(planID));
      case PlanAdvanced(:final plan):
        _plans[planID] = plan;
        changes.add(UpsertPlan(plan));
      case PlanUnchanged():
    }
  }
}
