part of '../ledger_state.dart';

const _clauseBudgetCategory = 16;
const _clauseBudgetLimit = 17;
const _clauseBudgetScopeUnique = 18;

extension LedgerStateBudgetInvariants on LedgerState {
  // MARK: - Category scope

  void _assertBudgetCategoryResolves() {
    for (final budget in _budgets.values) {
      final categoryID = budget.categoryID;
      if (categoryID == null) continue;

      if (!_categories.containsKey(categoryID)) {
        throw _violation(
          _clauseBudgetCategory,
          'budget ${budget.id} references unknown $categoryID',
        );
      }
    }
  }

  // MARK: - Limit

  void _assertBudgetLimitPositive() {
    for (final budget in _budgets.values) {
      if (budget.limit <= Decimal.zero) {
        throw _violation(
          _clauseBudgetLimit,
          'budget ${budget.id} has a nonpositive limit',
        );
      }
    }
  }

  // MARK: - Scope

  void _assertBudgetScopeUnique() {
    final owners = <String?, String>{};
    for (final budget in _budgets.values) {
      final first = owners.putIfAbsent(budget.categoryID, () => budget.id);
      if (first == budget.id) continue;

      throw _violation(
        _clauseBudgetScopeUnique,
        'budgets $first and ${budget.id} share the scope '
        '${budget.categoryID ?? 'overall'}',
      );
    }
  }
}
