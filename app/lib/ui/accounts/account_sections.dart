import 'package:analysis/read_models/card_statement_computation.dart';
import 'package:domain/domain.dart';
import 'package:flutter/foundation.dart' show immutable;

const _sectionOrder = [
  AccountType.cash,
  AccountType.checking,
  AccountType.savings,
  AccountType.card,
  AccountType.prepaid,
  AccountType.investment,
  AccountType.insurance,
  AccountType.other,
  AccountType.loan,
  AccountType.overdraft,
];

// MARK: - RowAmount
@immutable
sealed class RowAmount {
  const RowAmount();
}

// MARK: - SingleTotal
@immutable
class SingleTotal extends RowAmount {
  const SingleTotal(this.total);

  final Decimal total;
}

// MARK: - CardAmounts
@immutable
class CardAmounts extends RowAmount {
  const CardAmounts({
    required this.payable,
    required this.cycleAmount,
    required this.nextCut,
  });

  final Decimal payable;
  final Decimal? cycleAmount;
  final DateTime? nextCut;
}

// MARK: - PocketRow
@immutable
class PocketRow {
  const PocketRow({
    required this.id,
    required this.name,
    required this.balance,
  });

  final String id;
  final String name;
  final Decimal balance;
}

// MARK: - AccountRow
@immutable
class AccountRow {
  const AccountRow({
    required this.id,
    required this.name,
    required this.type,
    required this.amount,
    required this.ownBalance,
    required this.pockets,
  });

  final String id;
  final String name;
  final AccountType type;
  final RowAmount amount;
  final Decimal ownBalance;
  final List<PocketRow> pockets;
}

// MARK: - SectionHeader
@immutable
sealed class SectionHeader {
  const SectionHeader();
}

// MARK: - SubtotalHeader
@immutable
class SubtotalHeader extends SectionHeader {
  const SubtotalHeader(this.subtotal);

  final Decimal subtotal;
}

// MARK: - CardHeader
@immutable
class CardHeader extends SectionHeader {
  const CardHeader({required this.payable, required this.cycleAmount});

  final Decimal payable;
  final Decimal cycleAmount;
}

// MARK: - AccountSection
@immutable
class AccountSection {
  const AccountSection({
    required this.type,
    required this.rows,
    required this.header,
  });

  final AccountType type;
  final List<AccountRow> rows;
  final SectionHeader header;
}

// MARK: - Section Builder
List<AccountSection> accountSections(
  LedgerView state, {
  required DateTime now,
}) {
  final sourceIDs = state.moneySources.keys.toSet();
  final activePockets = state.activeSources;
  final entries = state.entries.values.toList();

  final byType = _activeAccountsByType(state);

  final sections = <AccountSection>[];
  for (final type in _sectionOrder) {
    final accounts = byType[type];
    if (accounts == null || accounts.isEmpty) continue;

    final rows = [
      for (final account in accounts)
        _row(
          account,
          state: state,
          entries: entries,
          sourceIDs: sourceIDs,
          activePockets: activePockets,
          now: now,
        ),
    ];

    sections.add(
      AccountSection(type: type, rows: rows, header: _header(type, rows)),
    );
  }
  return sections;
}

Map<AccountType, List<Account>> _activeAccountsByType(LedgerView state) {
  final byType = <AccountType, List<Account>>{};
  for (final account in state.activeAccounts) {
    (byType[account.type] ??= []).add(account);
  }
  return byType;
}

List<Account> accountsInMoneyListOrder(LedgerView state) {
  final byType = _activeAccountsByType(state);
  return [for (final type in _sectionOrder) ...?byType[type]];
}

// MARK: - Row Builder
AccountRow _row(
  Account account, {
  required LedgerView state,
  required List<Entry> entries,
  required Set<String> sourceIDs,
  required Set<String> activePockets,
  required DateTime now,
}) {
  final total = Accounting.accountTotal(
    account,
    entries: entries,
    sourceIDs: sourceIDs,
    activePockets: activePockets,
  );
  final ownBalance = Accounting.balance(
    of: account.id,
    entries: entries,
    sourceIDs: sourceIDs,
  );

  final pockets = [
    for (final pocket in state.activePockets(account))
      PocketRow(
        id: pocket.id,
        name: pocket.name,
        balance: Accounting.balance(
          of: pocket.id,
          entries: entries,
          sourceIDs: sourceIDs,
        ),
      ),
  ];

  final amount = account.type == AccountType.card
      ? _cardAmounts(state, account, total, now)
      : SingleTotal(total);

  return AccountRow(
    id: account.id,
    name: account.name,
    type: account.type,
    amount: amount,
    ownBalance: ownBalance,
    pockets: pockets,
  );
}

CardAmounts _cardAmounts(
  LedgerView state,
  Account account,
  Decimal total,
  DateTime now,
) {
  final statement = cardStatement(
    ledger: state,
    accountID: account.id,
    today: now,
  );
  if (statement == null) {
    final owed = -total;
    return CardAmounts(
      payable: owed < Decimal.zero ? Decimal.zero : owed,
      cycleAmount: null,
      nextCut: null,
    );
  }
  return CardAmounts(
    payable: statement.payable,
    cycleAmount: statement.cycleAmount,
    nextCut: statement.nextCut,
  );
}

// MARK: - Header Builder
SectionHeader _header(AccountType type, List<AccountRow> rows) {
  if (type == AccountType.card) {
    var payableSum = Decimal.zero;
    var cycleSum = Decimal.zero;
    for (final row in rows) {
      final amount = row.amount as CardAmounts;
      payableSum += amount.payable;
      cycleSum += amount.cycleAmount ?? Decimal.zero;
    }
    return CardHeader(payable: payableSum, cycleAmount: cycleSum);
  }

  var subtotal = Decimal.zero;
  for (final row in rows) {
    subtotal += (row.amount as SingleTotal).total;
  }
  return SubtotalHeader(subtotal);
}
