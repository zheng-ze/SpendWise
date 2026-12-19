part of '../ledger_state.dart';

extension LedgerStateReplay on LedgerState {
  // MARK: - Replay

  void apply(List<LedgerChange> changes) {
    for (final change in changes) {
      switch (change) {
        case UpsertAccount(:final account):
          _moneySources[account.id] = AccountSource(account);
        case UpsertPocket(:final pocket):
          _moneySources[pocket.id] = PocketSource(pocket);
        case UpsertCategory(:final category):
          _categories[category.id] = category;
        case UpsertEntry(:final entry):
          switch (entry.lifecycle) {
            case LifecycleState.archived:
              _entries.remove(entry.id);
              _binnedEntries[entry.id] = entry;
            case LifecycleState.active ||
                LifecycleState.referenceOnly ||
                LifecycleState.tombstoned:
              _binnedEntries.remove(entry.id);
              _entries[entry.id] = entry;
          }
        case UpsertPlan(:final plan):
          _plans[plan.id] = plan;
        case UpsertBudget(:final budget):
          _budgets[budget.id] = budget;
        case DeleteMoneySource(:final id):
          _moneySources.remove(id);
        case DeleteCategory(:final id):
          _categories.remove(id);
        case DeleteEntry(:final id):
          _entries.remove(id);
          _binnedEntries.remove(id);
        case DeletePlan(:final id):
          _plans.remove(id);
        case DeleteBudget(:final id):
          _budgets.remove(id);
      }
    }
  }
}
