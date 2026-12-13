import 'package:domain/domain.dart';

typedef LedgerCommit = List<LedgerChange> Function(
  List<LedgerChange> Function(LedgerState),
);

class LedgerCommands
    implements
        EntryCommands,
        AccountCommands,
        CategoryCommands,
        PlanCommands,
        BudgetCommands {
  const LedgerCommands(this._commit);

  final LedgerCommit _commit;

  // MARK: - Accounts

  @override
  List<LedgerChange> addAccount(Account account) =>
      _commit((state) => state.addAccount(account));

  @override
  List<LedgerChange> updateAccount(Account account) =>
      _commit((state) => state.updateAccount(account));

  @override
  List<LedgerChange> deleteAccount(String rawID) =>
      _commit((state) => state.deleteAccount(rawID));

  @override
  List<LedgerChange> restoreAccount(String rawID) =>
      _commit((state) => state.restoreAccount(rawID));

  @override
  List<LedgerChange> purgeAccount(String rawID) =>
      _commit((state) => state.purgeAccount(rawID));

  // MARK: - Pockets

  @override
  List<LedgerChange> addPocket(SubPocket pocket, String rawAccountID) =>
      _commit((state) => state.addPocket(pocket, rawAccountID));

  @override
  List<LedgerChange> updatePocket(SubPocket pocket) =>
      _commit((state) => state.updatePocket(pocket));

  @override
  List<LedgerChange> deletePocket(String rawID) =>
      _commit((state) => state.deletePocket(rawID));

  @override
  List<LedgerChange> restorePocket(String rawID) =>
      _commit((state) => state.restorePocket(rawID));

  @override
  List<LedgerChange> purgePocket(String rawID) =>
      _commit((state) => state.purgePocket(rawID));

  // MARK: - Entries

  @override
  List<LedgerChange> addEntry(Entry entry) =>
      _commit((state) => state.addEntry(entry));

  @override
  List<LedgerChange> updateEntry(Entry entry) =>
      _commit((state) => state.updateEntry(entry));

  @override
  List<LedgerChange> setOpeningBalance(
    Decimal amount,
    String rawHolderID, {
    DateTime? date,
  }) => _commit(
    (state) => state.setOpeningBalance(amount, rawHolderID, date: date),
  );

  @override
  List<LedgerChange> deleteEntry(String rawID) =>
      _commit((state) => state.deleteEntry(rawID));

  @override
  List<LedgerChange> archiveEntry(String rawID) =>
      _commit((state) => state.archiveEntry(rawID));

  @override
  List<LedgerChange> restoreEntry(String rawID) =>
      _commit((state) => state.restoreEntry(rawID));

  @override
  List<LedgerChange> purgeEntry(String rawID) =>
      _commit((state) => state.purgeEntry(rawID));

  // MARK: - Categories

  @override
  List<LedgerChange> addCategory(TransactionCategory category) =>
      _commit((state) => state.addCategory(category));

  @override
  List<LedgerChange> updateCategory(TransactionCategory category) =>
      _commit((state) => state.updateCategory(category));

  @override
  List<LedgerChange> deleteCategory(String rawID) =>
      _commit((state) => state.deleteCategory(rawID));

  @override
  List<LedgerChange> restoreCategory(String rawID) =>
      _commit((state) => state.restoreCategory(rawID));

  @override
  List<LedgerChange> purgeCategory(String rawID) =>
      _commit((state) => state.purgeCategory(rawID));

  // MARK: - Plans

  @override
  List<LedgerChange> addPlan(RecurringPlan plan) =>
      _commit((state) => state.addPlan(plan));

  @override
  List<LedgerChange> updatePlan(RecurringPlan plan) =>
      _commit((state) => state.updatePlan(plan));

  @override
  List<LedgerChange> deletePlan(String rawID) =>
      _commit((state) => state.deletePlan(rawID));

  @override
  List<LedgerChange> addPlanAndResolve(RecurringPlan plan, DateTime now) =>
      _commitAndResolve(now, (state) => state.addPlan(plan));

  @override
  List<LedgerChange> updatePlanAndResolve(RecurringPlan plan, DateTime now) =>
      _commitAndResolve(now, (state) => state.updatePlan(plan));

  List<LedgerChange> _commitAndResolve(
    DateTime now,
    List<LedgerChange> Function(LedgerState) mutator,
  ) => _commit((state) {
    final backup = LedgerState(
      moneySources: state.moneySources,
      entries: state.entries,
      binnedEntries: state.binnedEntries,
      categories: state.categories,
      plans: state.plans,
      budgets: state.budgets,
    );
    try {
      return [...mutator(state), ...state.resolvePlans(now).changes];
    } on Object {
      state.replaceContents(backup);
      rethrow;
    }
  });

  @override
  List<LedgerChange> resolvePlans(DateTime now) =>
      _commit((state) => state.resolvePlans(now).changes);

  // MARK: - Budgets

  @override
  List<LedgerChange> addBudget(String? categoryID, Decimal limit) =>
      _commit((state) => state.addBudget(categoryID, limit));

  @override
  List<LedgerChange> updateBudgetLimit(String rawBudgetID, Decimal limit) =>
      _commit((state) => state.updateBudgetLimit(rawBudgetID, limit));

  @override
  List<LedgerChange> deleteBudget(String rawID) =>
      _commit((state) => state.deleteBudget(rawID));
}
