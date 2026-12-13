import 'package:domain/domain.dart';
import 'package:spendwise/ledger/ledger.dart';

class LedgerCommandFacade
    implements
        EntryCommands,
        AccountCommands,
        CategoryCommands,
        PlanCommands,
        BudgetCommands {
  const LedgerCommandFacade(this._ledger);

  final Ledger _ledger;

  @override
  List<LedgerChange> addEntry(Entry entry) => _ledger.addEntry(entry);

  @override
  List<LedgerChange> updateEntry(Entry entry) => _ledger.updateEntry(entry);

  @override
  List<LedgerChange> setOpeningBalance(
    Decimal amount,
    String rawHolderID, {
    DateTime? date,
  }) => _ledger.setOpeningBalance(amount, rawHolderID, date: date);

  @override
  List<LedgerChange> deleteEntry(String rawID) => _ledger.deleteEntry(rawID);

  @override
  List<LedgerChange> archiveEntry(String rawID) => _ledger.archiveEntry(rawID);

  @override
  List<LedgerChange> restoreEntry(String rawID) => _ledger.restoreEntry(rawID);

  @override
  List<LedgerChange> purgeEntry(String rawID) => _ledger.purgeEntry(rawID);

  @override
  List<LedgerChange> addAccount(Account account) => _ledger.addAccount(account);

  @override
  List<LedgerChange> updateAccount(Account account) =>
      _ledger.updateAccount(account);

  @override
  List<LedgerChange> deleteAccount(String rawID) =>
      _ledger.deleteAccount(rawID);

  @override
  List<LedgerChange> restoreAccount(String rawID) =>
      _ledger.restoreAccount(rawID);

  @override
  List<LedgerChange> purgeAccount(String rawID) => _ledger.purgeAccount(rawID);

  @override
  List<LedgerChange> addPocket(SubPocket pocket, String rawAccountID) =>
      _ledger.addPocket(pocket, rawAccountID);

  @override
  List<LedgerChange> updatePocket(SubPocket pocket) =>
      _ledger.updatePocket(pocket);

  @override
  List<LedgerChange> deletePocket(String rawID) => _ledger.deletePocket(rawID);

  @override
  List<LedgerChange> restorePocket(String rawID) =>
      _ledger.restorePocket(rawID);

  @override
  List<LedgerChange> purgePocket(String rawID) => _ledger.purgePocket(rawID);

  @override
  List<LedgerChange> addCategory(TransactionCategory category) =>
      _ledger.addCategory(category);

  @override
  List<LedgerChange> updateCategory(TransactionCategory category) =>
      _ledger.updateCategory(category);

  @override
  List<LedgerChange> deleteCategory(String rawID) =>
      _ledger.deleteCategory(rawID);

  @override
  List<LedgerChange> restoreCategory(String rawID) =>
      _ledger.restoreCategory(rawID);

  @override
  List<LedgerChange> purgeCategory(String rawID) =>
      _ledger.purgeCategory(rawID);

  @override
  List<LedgerChange> addPlan(RecurringPlan plan) => _ledger.addPlan(plan);

  @override
  List<LedgerChange> updatePlan(RecurringPlan plan) => _ledger.updatePlan(plan);

  @override
  List<LedgerChange> deletePlan(String rawID) => _ledger.deletePlan(rawID);

  @override
  List<LedgerChange> addPlanAndResolve(RecurringPlan plan, DateTime now) =>
      _ledger.addPlanAndResolve(plan, now);

  @override
  List<LedgerChange> updatePlanAndResolve(RecurringPlan plan, DateTime now) =>
      _ledger.updatePlanAndResolve(plan, now);

  @override
  void resolvePlans(DateTime now) => _ledger.resolvePlans(now);

  @override
  List<LedgerChange> addBudget(String? categoryID, Decimal limit) =>
      _ledger.addBudget(categoryID, limit);

  @override
  List<LedgerChange> updateBudgetLimit(String rawBudgetID, Decimal limit) =>
      _ledger.updateBudgetLimit(rawBudgetID, limit);

  @override
  List<LedgerChange> deleteBudget(String rawID) => _ledger.deleteBudget(rawID);
}
