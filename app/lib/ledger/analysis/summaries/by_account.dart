import 'package:domain/domain.dart';
import 'package:flutter/foundation.dart';
import 'package:spendwise/ledger/analysis/percent_shares.dart';
import 'package:spendwise/ledger/analysis/scope.dart';

// MARK: - Row

@immutable
class AccountActivity {
  const AccountActivity({
    required this.account,
    required this.spent,
    required this.income,
    required this.spendingSharePercent,
  });

  final Account account;

  final Decimal spent;

  final Decimal income;

  final Decimal? spendingSharePercent;

  @override
  bool operator ==(Object other) {
    return other is AccountActivity &&
        other.account == account &&
        other.spent == spent &&
        other.income == income &&
        other.spendingSharePercent == spendingSharePercent;
  }

  @override
  int get hashCode => Object.hash(account, spent, income, spendingSharePercent);
}

// MARK: - Result

@immutable
class ByAccount {
  ByAccount({
    required this.window,
    required this.totalSpent,
    required this.totalIncome,
    required List<AccountActivity> accounts,
  }) : accounts = List.unmodifiable(accounts);

  final DateRange window;

  final Decimal totalSpent;

  final Decimal totalIncome;

  final List<AccountActivity> accounts;

  @override
  bool operator ==(Object other) {
    return other is ByAccount &&
        other.window == window &&
        other.totalSpent == totalSpent &&
        other.totalIncome == totalIncome &&
        listEquals(other.accounts, accounts);
  }

  @override
  int get hashCode =>
      Object.hash(window, totalSpent, totalIncome, Object.hashAll(accounts));
}

// MARK: - Query

ByAccount byAccount({required LedgerState ledger, required DateRange window}) {
  final range = normalizedWindow(window);
  final sourceIDs = ledger.moneySources.keys.toSet();
  final spent = <String, Decimal>{};
  final income = <String, Decimal>{};
  for (final entry in ledger.entries.values) {
    if (!range.contains(entry.date)) continue;
    _addItems(entry, ledger, sourceIDs, spent, income);
  }

  final listed = _listedAccounts(ledger, spent, income)..sort(_rowOrder);
  final spendAmounts = [
    for (final account in listed) spent[account.id] ?? Decimal.zero,
  ];
  final totalSpent = spendAmounts.fold(Decimal.zero, (sum, a) => sum + a);
  final totalIncome = income.values.fold(Decimal.zero, (sum, a) => sum + a);
  final shares = _shares(listed, spendAmounts, totalSpent);
  return ByAccount(
    window: range,
    totalSpent: totalSpent,
    totalIncome: totalIncome,
    accounts: [
      for (var index = 0; index < listed.length; index++)
        AccountActivity(
          account: listed[index],
          spent: spendAmounts[index],
          income: income[listed[index].id] ?? Decimal.zero,
          spendingSharePercent: shares?[index],
        ),
    ],
  );
}

// MARK: - Helpers

void _addItems(
  Entry entry,
  LedgerState ledger,
  Set<String> sourceIDs,
  Map<String, Decimal> spent,
  Map<String, Decimal> income,
) {
  for (final item in Accounting.classify(entry, sourceIDs, ledger)) {
    final owner = _owningAccount(_holderID(entry, item), ledger);
    final totals = item.kind == CategoryKind.expense ? spent : income;
    _add(totals, owner.id, item.amount);
  }
}

void _add(Map<String, Decimal> totals, String id, Decimal amount) {
  totals.update(id, (sum) => sum + amount, ifAbsent: () => amount);
}

String _holderID(Entry entry, AnalysisItem item) {
  final isTransferIncome = item.kind == CategoryKind.income && entry.isTransfer;
  final destination = isTransferIncome ? entry.destinationID : null;
  return destination ?? entry.sourceID;
}

Account _owningAccount(String holderID, LedgerState ledger) {
  final account =
      ledger.moneySources[holderID]?.asAccount ??
      ledger.owningAccount(holderID);
  if (account == null) {
    throw StateError('Holder $holderID has no owning account.');
  }
  return account;
}

List<Account> _listedAccounts(
  LedgerState ledger,
  Map<String, Decimal> spent,
  Map<String, Decimal> income,
) {
  return [
    for (final source in ledger.moneySources.values)
      if (source.asAccount case final account?)
        if (_isListed(account, spent, income)) account,
  ];
}

bool _isListed(
  Account account,
  Map<String, Decimal> spent,
  Map<String, Decimal> income,
) {
  return account.lifecycle.isActive ||
      spent.containsKey(account.id) ||
      income.containsKey(account.id);
}

int _rowOrder(Account a, Account b) {
  final byType = a.type.code.compareTo(b.type.code);
  if (byType != 0) return byType;
  final byName = a.name.compareTo(b.name);
  if (byName != 0) return byName;
  return a.id.compareTo(b.id);
}

List<Decimal>? _shares(
  List<Account> accounts,
  List<Decimal> spendAmounts,
  Decimal totalSpent,
) {
  if (totalSpent <= Decimal.zero) return null;
  return largestRemainderSharePercents(
    amounts: spendAmounts,
    total: totalSpent,
    tieOrder: (a, b) => accounts[a].id.compareTo(accounts[b].id),
  );
}
