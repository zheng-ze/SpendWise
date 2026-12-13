import 'package:domain/domain.dart';
import 'package:flutter/foundation.dart';

import 'package:spendwise/ledger/event_bus.dart';

class Ledger extends ChangeNotifier
    implements
        EntryCommands,
        AccountCommands,
        CategoryCommands,
        PlanCommands,
        BudgetCommands {
  Ledger({LedgerState? state, EventBus? bus})
    : _state = state ?? LedgerState(),
      bus = bus ?? EventBus();

  final LedgerState _state;

  final EventBus bus;

  late final LedgerView state = LedgerView.of(_state);

  int _revision = 0;

  int get revision => _revision;

  // MARK: - Commit

  List<LedgerChange> _mutate(List<LedgerChange> Function(LedgerState) mutator) {
    assert(ChangeNotifier.debugAssertNotDisposed(this));

    final changes = mutator(_state);
    assert(() {
      _state.assertInvariants();
      return true;
    }());
    return _commit(changes);
  }

  List<LedgerChange> _commit(List<LedgerChange> changes) {
    if (changes.isEmpty) return changes;
    _revision += 1;
    bus.publish(changes);
    notifyListeners();
    return changes;
  }

  // MARK: - Accounts

  @override
  List<LedgerChange> addAccount(Account account) =>
      _mutate((state) => state.addAccount(account));

  @override
  List<LedgerChange> updateAccount(Account account) =>
      _mutate((state) => state.updateAccount(account));

  @override
  List<LedgerChange> deleteAccount(String rawID) =>
      _mutate((state) => state.deleteAccount(rawID));

  @override
  List<LedgerChange> restoreAccount(String rawID) =>
      _mutate((state) => state.restoreAccount(rawID));

  @override
  List<LedgerChange> purgeAccount(String rawID) =>
      _mutate((state) => state.purgeAccount(rawID));

  // MARK: - Pockets

  @override
  List<LedgerChange> addPocket(SubPocket pocket, String rawAccountID) =>
      _mutate((state) => state.addPocket(pocket, rawAccountID));

  @override
  List<LedgerChange> updatePocket(SubPocket pocket) =>
      _mutate((state) => state.updatePocket(pocket));

  @override
  List<LedgerChange> deletePocket(String rawID) =>
      _mutate((state) => state.deletePocket(rawID));

  @override
  List<LedgerChange> restorePocket(String rawID) =>
      _mutate((state) => state.restorePocket(rawID));

  @override
  List<LedgerChange> purgePocket(String rawID) =>
      _mutate((state) => state.purgePocket(rawID));

  // MARK: - Entries

  @override
  List<LedgerChange> addEntry(Entry entry) =>
      _mutate((state) => state.addEntry(entry));

  @override
  List<LedgerChange> updateEntry(Entry entry) =>
      _mutate((state) => state.updateEntry(entry));

  @override
  List<LedgerChange> setOpeningBalance(
    Decimal amount,
    String rawHolderID, {
    DateTime? date,
  }) => _mutate(
    (state) => state.setOpeningBalance(amount, rawHolderID, date: date),
  );

  @override
  List<LedgerChange> deleteEntry(String rawID) =>
      _mutate((state) => state.deleteEntry(rawID));

  @override
  List<LedgerChange> archiveEntry(String rawID) =>
      _mutate((state) => state.archiveEntry(rawID));

  @override
  List<LedgerChange> restoreEntry(String rawID) =>
      _mutate((state) => state.restoreEntry(rawID));

  @override
  List<LedgerChange> purgeEntry(String rawID) =>
      _mutate((state) => state.purgeEntry(rawID));

  // MARK: - Categories

  @override
  List<LedgerChange> addCategory(TransactionCategory category) =>
      _mutate((state) => state.addCategory(category));

  @override
  List<LedgerChange> updateCategory(TransactionCategory category) =>
      _mutate((state) => state.updateCategory(category));

  @override
  List<LedgerChange> deleteCategory(String rawID) =>
      _mutate((state) => state.deleteCategory(rawID));

  @override
  List<LedgerChange> restoreCategory(String rawID) =>
      _mutate((state) => state.restoreCategory(rawID));

  @override
  List<LedgerChange> purgeCategory(String rawID) =>
      _mutate((state) => state.purgeCategory(rawID));

  // MARK: - Plans

  @override
  List<LedgerChange> addPlan(RecurringPlan plan) =>
      _mutate((state) => state.addPlan(plan));

  @override
  List<LedgerChange> updatePlan(RecurringPlan plan) =>
      _mutate((state) => state.updatePlan(plan));

  @override
  List<LedgerChange> deletePlan(String rawID) =>
      _mutate((state) => state.deletePlan(rawID));

  @override
  List<LedgerChange> addPlanAndResolve(RecurringPlan plan, DateTime now) =>
      _mutateAndResolve(now, (state) => state.addPlan(plan));

  @override
  List<LedgerChange> updatePlanAndResolve(RecurringPlan plan, DateTime now) =>
      _mutateAndResolve(now, (state) => state.updatePlan(plan));

  List<LedgerChange> _mutateAndResolve(
    DateTime now,
    List<LedgerChange> Function(LedgerState) mutator,
  ) => _mutate(
    (state) => [...mutator(state), ...state.resolvePlans(now).changes],
  );

  @override
  void resolvePlans(DateTime now) {
    _mutate((state) => state.resolvePlans(now).changes);
  }

  // MARK: - Budgets

  @override
  List<LedgerChange> addBudget(String? categoryID, Decimal limit) =>
      _mutate((state) => state.addBudget(categoryID, limit));

  @override
  List<LedgerChange> updateBudgetLimit(String rawBudgetID, Decimal limit) =>
      _mutate((state) => state.updateBudgetLimit(rawBudgetID, limit));

  @override
  List<LedgerChange> deleteBudget(String rawID) =>
      _mutate((state) => state.deleteBudget(rawID));

  // MARK: - Replace

  List<LedgerChange> replaceContents(LedgerState replacement) =>
      _mutate((state) => state.replaceContents(replacement));

  // MARK: - Queries

  List<TransactionCategory> categories(CategoryKind kind) =>
      _state.categoriesGroupedByParent(kind);
}
