import 'package:domain/domain.dart';
import 'package:equatable/equatable.dart';
import 'package:spendwise/ui/accounts/account_sections.dart';
import 'package:spendwise/ui/format/money_format.dart';

// MARK: - OverviewSavingsPocket
class OverviewSavingsPocket extends Equatable {
  const OverviewSavingsPocket({required this.name, required this.balance});

  final String name;
  final String balance;

  @override
  List<Object?> get props => [name, balance];
}

// MARK: - OverviewPocketChoice
class OverviewPocketChoice extends Equatable {
  const OverviewPocketChoice({required this.id, required this.name});

  final String id;
  final String name;

  @override
  List<Object?> get props => [id, name];
}

// MARK: - OverviewPocketGroup
class OverviewPocketGroup extends Equatable {
  const OverviewPocketGroup({
    required this.accountID,
    required this.accountName,
    required this.pockets,
  });

  final String accountID;
  final String accountName;
  final List<OverviewPocketChoice> pockets;

  @override
  List<Object?> get props => [accountID, accountName, pockets];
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
