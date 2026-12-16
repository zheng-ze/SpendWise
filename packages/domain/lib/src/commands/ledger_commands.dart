import 'package:decimal/decimal.dart';
import 'package:domain/src/accounts/account.dart';
import 'package:domain/src/accounts/sub_pocket.dart';
import 'package:domain/src/entries/entry.dart';
import 'package:domain/src/entries/transaction_category.dart';
import 'package:domain/src/ledger_change.dart';
import 'package:domain/src/plans/recurring_plan.dart';

abstract interface class EntryCommands {
  List<LedgerChange> addEntry(Entry entry);

  List<LedgerChange> updateEntry(Entry entry);

  List<LedgerChange> setOpeningBalance(
    Decimal amount,
    String rawHolderID, {
    required DateTime date,
  });

  List<LedgerChange> deleteEntry(String rawID);

  List<LedgerChange> archiveEntry(String rawID);

  List<LedgerChange> restoreEntry(String rawID);

  List<LedgerChange> purgeEntry(String rawID);
}

abstract interface class AccountCommands {
  List<LedgerChange> addAccount(Account account);

  List<LedgerChange> updateAccount(Account account);

  List<LedgerChange> deleteAccount(String rawID);

  List<LedgerChange> restoreAccount(String rawID);

  List<LedgerChange> purgeAccount(String rawID);

  List<LedgerChange> addPocket(SubPocket pocket, String rawAccountID);

  List<LedgerChange> updatePocket(SubPocket pocket);

  List<LedgerChange> deletePocket(String rawID);

  List<LedgerChange> restorePocket(String rawID);

  List<LedgerChange> purgePocket(String rawID);
}

abstract interface class CategoryCommands {
  List<LedgerChange> addCategory(TransactionCategory category);

  List<LedgerChange> updateCategory(TransactionCategory category);

  List<LedgerChange> deleteCategory(String rawID);

  List<LedgerChange> restoreCategory(String rawID);

  List<LedgerChange> purgeCategory(String rawID);
}

abstract interface class PlanCommands {
  List<LedgerChange> addPlan(RecurringPlan plan);

  List<LedgerChange> updatePlan(RecurringPlan plan);

  List<LedgerChange> deletePlan(String rawID);

  List<LedgerChange> addPlanAndResolve(RecurringPlan plan, DateTime now);

  List<LedgerChange> updatePlanAndResolve(RecurringPlan plan, DateTime now);

  List<LedgerChange> resolvePlans(DateTime now);
}

abstract interface class BudgetCommands {
  List<LedgerChange> addBudget(String? categoryID, Decimal limit);

  List<LedgerChange> updateBudgetLimit(String rawBudgetID, Decimal limit);

  List<LedgerChange> deleteBudget(String rawID);
}
