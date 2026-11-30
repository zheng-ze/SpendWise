import 'package:domain/domain.dart';
import 'package:flutter/foundation.dart' show immutable, listEquals;

import 'package:spendwise/ui/accounts/account_sections.dart';
import 'package:spendwise/ui/format/money_format.dart';

// MARK: - Constants
const _ownBalanceLabel = 'Own balance';
const _pocketWord = 'pocket';
const _pocketsWord = 'pockets';
const _wordCountLimit = 10;
const _countWords = [
  'zero',
  'one',
  'two',
  'three',
  'four',
  'five',
  'six',
  'seven',
  'eight',
  'nine',
];

// MARK: - OverviewBalanceLine
@immutable
class OverviewBalanceLine {
  const OverviewBalanceLine({required this.label, required this.amount});

  final String label;
  final String amount;

  @override
  bool operator ==(Object other) =>
      other is OverviewBalanceLine &&
      other.label == label &&
      other.amount == amount;

  @override
  int get hashCode => Object.hash(label, amount);
}

// MARK: - OverviewBalanceBreakdown
@immutable
class OverviewBalanceBreakdown {
  const OverviewBalanceBreakdown({required this.note, required this.lines});

  final String note;
  final List<OverviewBalanceLine> lines;

  @override
  bool operator ==(Object other) =>
      other is OverviewBalanceBreakdown &&
      other.note == note &&
      listEquals(other.lines, lines);

  @override
  int get hashCode => Object.hash(note, Object.hashAll(lines));
}

// MARK: - OverviewBalanceRow
@immutable
class OverviewBalanceRow {
  const OverviewBalanceRow({
    required this.id,
    required this.name,
    required this.total,
    this.breakdown,
  });

  final String id;
  final String name;
  final String total;
  final OverviewBalanceBreakdown? breakdown;

  @override
  bool operator ==(Object other) =>
      other is OverviewBalanceRow &&
      other.id == id &&
      other.name == name &&
      other.total == total &&
      other.breakdown == breakdown;

  @override
  int get hashCode => Object.hash(id, name, total, breakdown);
}

// MARK: - OverviewAccountChoice
@immutable
class OverviewAccountChoice {
  const OverviewAccountChoice({
    required this.id,
    required this.name,
    required this.total,
    required this.isPocket,
  });

  final String id;
  final String name;
  final String total;
  final bool isPocket;

  @override
  bool operator ==(Object other) =>
      other is OverviewAccountChoice &&
      other.id == id &&
      other.name == name &&
      other.total == total &&
      other.isPocket == isPocket;

  @override
  int get hashCode => Object.hash(id, name, total, isPocket);
}

// MARK: - Mapping
List<OverviewBalanceRow> overviewAccountBalanceRows(
  LedgerState state,
  Set<String> chosenIDs,
) {
  final figures = _Figures(state);
  final rows = <OverviewBalanceRow>[];
  for (final account in accountsInMoneyListOrder(state)) {
    final pockets = state.activePockets(account);
    if (chosenIDs.contains(account.id)) {
      rows.add(_accountRow(account, pockets, figures));
    }
    for (final pocket in pockets) {
      if (!chosenIDs.contains(pocket.id)) continue;
      rows.add(
        OverviewBalanceRow(
          id: pocket.id,
          name: state.sourceName(pocket.id) ?? pocket.name,
          total: figures.balanceText(pocket.id),
        ),
      );
    }
  }
  return rows;
}

List<OverviewAccountChoice> overviewAccountChoices(LedgerState state) {
  final figures = _Figures(state);
  final choices = <OverviewAccountChoice>[];
  for (final account in accountsInMoneyListOrder(state)) {
    choices.add(
      OverviewAccountChoice(
        id: account.id,
        name: account.name,
        total: figures.totalText(account),
        isPocket: false,
      ),
    );
    for (final pocket in state.activePockets(account)) {
      choices.add(
        OverviewAccountChoice(
          id: pocket.id,
          name: pocket.name,
          total: figures.balanceText(pocket.id),
          isPocket: true,
        ),
      );
    }
  }
  return choices;
}

Set<String> toggledAccountChoice(Set<String> chosen, String id) {
  final next = {...chosen};
  if (!next.remove(id)) next.add(id);
  return next;
}

// MARK: - Helpers
OverviewBalanceRow _accountRow(
  Account account,
  List<SubPocket> pockets,
  _Figures figures,
) {
  final total = figures.totalText(account);
  if (pockets.isEmpty) {
    return OverviewBalanceRow(id: account.id, name: account.name, total: total);
  }
  final lines = [
    OverviewBalanceLine(
      label: _ownBalanceLabel,
      amount: figures.balanceText(account.id),
    ),
    for (final pocket in pockets)
      OverviewBalanceLine(
        label: pocket.name,
        amount: figures.balanceText(pocket.id),
      ),
  ];
  return OverviewBalanceRow(
    id: account.id,
    name: account.name,
    total: total,
    breakdown: OverviewBalanceBreakdown(
      note: _breakdownNote(pockets.length),
      lines: lines,
    ),
  );
}

String _breakdownNote(int pocketCount) {
  final count = pocketCount < _wordCountLimit
      ? _countWords[pocketCount]
      : '$pocketCount';
  final noun = pocketCount == 1 ? _pocketWord : _pocketsWord;
  return '$_ownBalanceLabel and $count $noun, counted once';
}

class _Figures {
  _Figures(LedgerState state)
    : _sourceIDs = state.moneySources.keys.toSet(),
      _activePockets = state.activeSources,
      _entries = state.entries.values.toList();

  final Set<String> _sourceIDs;
  final Set<String> _activePockets;
  final List<Entry> _entries;

  String totalText(Account account) {
    final total = Accounting.accountTotal(
      account,
      entries: _entries,
      sourceIDs: _sourceIDs,
      activePockets: _activePockets,
    );
    return formatMoney(total, symbol: false);
  }

  String balanceText(String id) {
    final balance = Accounting.balance(
      of: id,
      entries: _entries,
      sourceIDs: _sourceIDs,
    );
    return formatMoney(balance, symbol: false);
  }
}
