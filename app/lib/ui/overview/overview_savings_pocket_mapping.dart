import 'package:domain/domain.dart';
import 'package:flutter/foundation.dart' show immutable, listEquals;

import 'package:spendwise/ui/accounts/account_sections.dart';
import 'package:spendwise/ui/format/money_format.dart';

// MARK: - OverviewSavingsPocket
@immutable
class OverviewSavingsPocket {
  const OverviewSavingsPocket({required this.name, required this.balance});

  final String name;
  final String balance;

  @override
  bool operator ==(Object other) =>
      other is OverviewSavingsPocket &&
      other.name == name &&
      other.balance == balance;

  @override
  int get hashCode => Object.hash(name, balance);
}

// MARK: - OverviewPocketChoice
@immutable
class OverviewPocketChoice {
  const OverviewPocketChoice({required this.id, required this.name});

  final String id;
  final String name;

  @override
  bool operator ==(Object other) =>
      other is OverviewPocketChoice && other.id == id && other.name == name;

  @override
  int get hashCode => Object.hash(id, name);
}

// MARK: - OverviewPocketGroup
@immutable
class OverviewPocketGroup {
  const OverviewPocketGroup({
    required this.accountID,
    required this.accountName,
    required this.pockets,
  });

  final String accountID;
  final String accountName;
  final List<OverviewPocketChoice> pockets;

  @override
  bool operator ==(Object other) =>
      other is OverviewPocketGroup &&
      other.accountID == accountID &&
      other.accountName == accountName &&
      listEquals(other.pockets, pockets);

  @override
  int get hashCode =>
      Object.hash(accountID, accountName, Object.hashAll(pockets));
}

// MARK: - Mapping
OverviewSavingsPocket? overviewSavingsPocket(
  LedgerState state,
  String? chosenID,
) {
  if (chosenID == null) return null;
  for (final account in accountsInMoneyListOrder(state)) {
    for (final pocket in state.activePockets(account)) {
      if (pocket.id == chosenID) return _savingsPocket(state, pocket);
    }
  }
  return null;
}

List<OverviewPocketGroup> overviewPocketGroups(LedgerState state) {
  final groups = <OverviewPocketGroup>[];
  for (final account in accountsInMoneyListOrder(state)) {
    final activePockets = state.activePockets(account);
    if (activePockets.isEmpty) continue;
    final choices = [
      for (final pocket in activePockets)
        OverviewPocketChoice(id: pocket.id, name: pocket.name),
    ];
    final group = OverviewPocketGroup(
      accountID: account.id,
      accountName: account.name,
      pockets: choices,
    );
    groups.add(group);
  }
  return groups;
}

// MARK: - Helpers
OverviewSavingsPocket _savingsPocket(LedgerState state, SubPocket pocket) {
  final balance = Accounting.balance(
    of: pocket.id,
    entries: state.entries.values.toList(),
    sourceIDs: state.moneySources.keys.toSet(),
  );
  return OverviewSavingsPocket(
    name: pocket.name,
    balance: formatMoney(balance, symbol: false),
  );
}
