part of '../ledger_state.dart';

typedef _PlanBlock = ({
  PlanBlockCause cause,
  String? referenceID,
  String? restoreID,
});

extension LedgerStatePlanAttention on LedgerView {
  List<BlockedPlan> blockedPlans({required DateTime today}) {
    final day = startOfDayUtc(today);
    return [for (final plan in _plansByID) ?_blockedPlan(plan, day)];
  }

  List<RecurringPlan> get _plansByID => [
    for (final id in _plans.keys.toList()..sort()) ?_plans[id],
  ];

  BlockedPlan? _blockedPlan(RecurringPlan plan, DateTime day) {
    final due = plan.occurrences(after: plan.lastResolvedDate, upTo: day);
    final failing = <(DateTime, _PlanBlock)>[];
    for (final date in due) {
      final entry = plan.template.makeEntry(plan.id, date);
      if (_isRecorded(entry.id)) continue;

      final block = _blockOf(entry);
      if (block != null) failing.add((date, block));
    }
    final first = failing.firstOrNull;
    if (first == null) return null;

    final (firstMissed, firstBlock) = first;
    return BlockedPlan(
      planID: plan.id,
      firstMissed: firstMissed,
      missedCount: failing.length,
      cause: firstBlock.cause,
      referenceID: firstBlock.referenceID,
      restoreID: firstBlock.restoreID,
    );
  }

  bool _isRecorded(String entryID) =>
      _entries.containsKey(entryID) || _binnedEntries.containsKey(entryID);

  _PlanBlock? _blockOf(Entry entry) {
    try {
      _validated(entry);
      return null;
    } on ZeroAmount {
      return (
        cause: PlanBlockCause.zeroAmount,
        referenceID: null,
        restoreID: null,
      );
    } on CategoryKindMismatch {
      return (
        cause: PlanBlockCause.categoryKindMismatch,
        referenceID: entry.categoryID,
        restoreID: null,
      );
    } on UnknownCategory catch (error) {
      return (
        cause: PlanBlockCause.categoryUnavailable,
        referenceID: error.id,
        restoreID: null,
      );
    } on UnknownHolder catch (error) {
      return (
        cause: PlanBlockCause.holderUnavailable,
        referenceID: error.id,
        restoreID: null,
      );
    } on InactiveReference catch (error) {
      return _inactiveBlock(error.id);
    }
  }

  _PlanBlock _inactiveBlock(String id) {
    final category = _categories[id];
    if (category != null) return _inactiveCategoryBlock(category);

    return _inactiveHolderBlock(id);
  }

  _PlanBlock _inactiveCategoryBlock(TransactionCategory category) {
    if (category.lifecycle != LifecycleState.archived) {
      return (
        cause: PlanBlockCause.categoryUnavailable,
        referenceID: category.id,
        restoreID: null,
      );
    }

    final parent = _categories[category.parentID];
    final parentArchived =
        parent != null && parent.lifecycle == LifecycleState.archived;
    return (
      cause: PlanBlockCause.categoryInBin,
      referenceID: category.id,
      restoreID: parentArchived ? parent.id : category.id,
    );
  }

  _PlanBlock _inactiveHolderBlock(String id) {
    if (_moneySources[id]?.lifecycle != LifecycleState.archived) {
      return (
        cause: PlanBlockCause.holderUnavailable,
        referenceID: id,
        restoreID: null,
      );
    }

    final owner = _owningAccount(id);
    final ownerArchived =
        owner != null && owner.lifecycle == LifecycleState.archived;
    return (
      cause: PlanBlockCause.holderInBin,
      referenceID: id,
      restoreID: ownerArchived ? owner.id : id,
    );
  }
}
