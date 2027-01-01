import 'package:analysis/budgets/budget_spend.dart';
import 'package:analysis/read_models/classification.dart';
import 'package:domain/domain.dart';
import 'package:spendwise/ledger/ledger.dart';

extension LedgerQueries on Ledger {
  Account accountNamed(String name) => state.moneySources.values
      .map((source) => source.asAccount)
      .nonNulls
      .singleWhere((account) => account.name == name);

  SubPocket pocketNamed(String name) => state.moneySources.values
      .map((source) => source.asPocket)
      .nonNulls
      .singleWhere((pocket) => pocket.name == name);

  TransactionCategory categoryNamed(String name) =>
      state.categories.values.where((category) => category.name == name).single;

  Entry entryNamed(String name) => entriesNamed(name).single;

  List<Entry> entriesNamed(String name) => [
    for (final entry in state.entries.values)
      if (entry.name == name) entry,
  ];

  List<DateTime> datesOf(String name) =>
      [for (final entry in entriesNamed(name)) entry.date]..sort();

  Decimal balanceOf(String holderID) => Accounting.balance(
    of: holderID,
    entries: state.entries.values.toList(),
    sourceIDs: state.moneySources.keys.toSet(),
  );

  Decimal totalOf(Account account) => Accounting.accountTotal(
    account,
    entries: state.entries.values.toList(),
    sourceIDs: state.moneySources.keys.toSet(),
    activePockets: state.activeSources,
  );

  Decimal get netWorth {
    final totals = Accounting.netWorth(state);
    return totals.asset - totals.liability;
  }

  Decimal spentInMonth(TransactionCategory category, DateTime month) =>
      budgetSpend(
        Budget(categoryID: category.id, limit: Decimal.zero),
        YearMonth.fromUtc(startOfDayUtc(month)),
        analysisItems(state),
        state,
      );
}
