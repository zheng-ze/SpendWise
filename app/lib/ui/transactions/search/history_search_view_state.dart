import 'package:domain/domain.dart';
import 'package:flutter/foundation.dart';

import 'package:spendwise/ui/format/money_format.dart';

sealed class HistorySearchViewState {
  const HistorySearchViewState();
}

@immutable
final class HistorySearchPending extends HistorySearchViewState {
  const HistorySearchPending();

  @override
  bool operator ==(Object other) => other is HistorySearchPending;

  @override
  int get hashCode => (HistorySearchPending).hashCode;
}

@immutable
final class HistorySearchFailed extends HistorySearchViewState {
  const HistorySearchFailed();

  @override
  bool operator ==(Object other) => other is HistorySearchFailed;

  @override
  int get hashCode => (HistorySearchFailed).hashCode;
}

@immutable
final class HistorySearchReady extends HistorySearchViewState {
  HistorySearchReady(List<HistorySearchMonthGroup> groups)
    : groups = List.unmodifiable(groups);

  final List<HistorySearchMonthGroup> groups;

  @override
  bool operator ==(Object other) =>
      other is HistorySearchReady && listEquals(other.groups, groups);

  @override
  int get hashCode => Object.hashAll(groups);
}

@immutable
class HistorySearchMonthGroup {
  HistorySearchMonthGroup({
    required this.monthLabel,
    required List<HistorySearchRow> rows,
    required this.income,
    required this.expense,
    required this.net,
  }) : rows = List.unmodifiable(rows);

  final String monthLabel;
  final List<HistorySearchRow> rows;
  final Decimal income;
  final Decimal expense;
  final Decimal net;

  @override
  bool operator ==(Object other) =>
      other is HistorySearchMonthGroup &&
      other.monthLabel == monthLabel &&
      listEquals(other.rows, rows) &&
      other.income == income &&
      other.expense == expense &&
      other.net == net;

  @override
  int get hashCode =>
      Object.hash(monthLabel, Object.hashAll(rows), income, expense, net);
}

@immutable
class HistorySearchRow {
  HistorySearchRow({
    required String entryId,
    required this.title,
    required this.caption,
    required this.amount,
    required this.amountKind,
  }) : entryId = normalizedID(entryId);

  final String entryId;
  final String title;
  final String caption;
  final Decimal amount;
  final AmountKind amountKind;

  @override
  bool operator ==(Object other) =>
      other is HistorySearchRow &&
      other.entryId == entryId &&
      other.title == title &&
      other.caption == caption &&
      other.amount == amount &&
      other.amountKind == amountKind;

  @override
  int get hashCode => Object.hash(entryId, title, caption, amount, amountKind);
}
