import 'package:domain/domain.dart';
import 'package:flutter/foundation.dart';

import 'package:spendwise/ui/format/date_format.dart';
import 'package:spendwise/ui/format/money_format.dart';
import 'package:spendwise/ui/plans/plan_cash_flow/plans_cash_flow_axis.dart';
import 'package:spendwise/ui/plans/plan_projection.dart';

// MARK: - Constants
const _cashFlowSubLinePrefix = 'On ';
const _cashFlowSubLineMiddle = ', from ';
const _cashFlowSubLineSuffix = ' today';
const _cashFlowLowestPrefix = 'Lowest balance: ';
const _cashFlowLowestOn = ' on ';
const _cashFlowLowestToday = ' (today)';
const _cashFlowChargedPrefix = 'Charged to ';
const _cashFlowCreditedPrefix = 'Credited to ';
const _cashFlowMovesPrefix = 'Moves ';
const _cashFlowKeySeparator = '|';

// MARK: - PlansCashFlowChart
@immutable
class PlansCashFlowChart {
  PlansCashFlowChart({
    required List<double> balances,
    required this.todayBalance,
    required this.lowestIndex,
    required this.minY,
    required this.maxY,
    required this.minLabel,
    required this.maxLabel,
    required List<String> dateLabels,
  }) : balances = List.unmodifiable(balances),
       dateLabels = List.unmodifiable(dateLabels);

  final List<double> balances;
  final double todayBalance;
  final int lowestIndex;
  final double minY;
  final double maxY;
  final String minLabel;
  final String maxLabel;
  final List<String> dateLabels;

  @override
  bool operator ==(Object other) {
    return other is PlansCashFlowChart &&
        listEquals(other.balances, balances) &&
        other.todayBalance == todayBalance &&
        other.lowestIndex == lowestIndex &&
        other.minY == minY &&
        other.maxY == maxY &&
        other.minLabel == minLabel &&
        other.maxLabel == maxLabel &&
        listEquals(other.dateLabels, dateLabels);
  }

  @override
  int get hashCode => Object.hash(
    Object.hashAll(balances),
    todayBalance,
    lowestIndex,
    minY,
    maxY,
    minLabel,
    maxLabel,
    Object.hashAll(dateLabels),
  );
}

// MARK: - PlansCashFlowRow
@immutable
class PlansCashFlowRow {
  const PlansCashFlowRow({
    required this.key,
    required this.name,
    required this.day,
    required this.month,
    required this.amount,
    required this.kind,
    required this.effect,
  });

  final String key;
  final String name;
  final String day;
  final String month;
  final String amount;
  final AmountKind kind;
  final String effect;

  @override
  bool operator ==(Object other) {
    return other is PlansCashFlowRow &&
        other.key == key &&
        other.name == name &&
        other.day == day &&
        other.month == month &&
        other.amount == amount &&
        other.kind == kind &&
        other.effect == effect;
  }

  @override
  int get hashCode => Object.hash(key, name, day, month, amount, kind, effect);
}

// MARK: - PlansCashFlowTileView
@immutable
class PlansCashFlowTileView {
  PlansCashFlowTileView({
    required this.endBalance,
    required this.subLine,
    required this.lowestLabel,
    required this.chart,
    required List<PlansCashFlowRow> rows,
  }) : rows = List.unmodifiable(rows);

  final String endBalance;
  final String subLine;
  final String lowestLabel;
  final PlansCashFlowChart chart;
  final List<PlansCashFlowRow> rows;

  @override
  bool operator ==(Object other) {
    return other is PlansCashFlowTileView &&
        other.endBalance == endBalance &&
        other.subLine == subLine &&
        other.lowestLabel == lowestLabel &&
        other.chart == chart &&
        listEquals(other.rows, rows);
  }

  @override
  int get hashCode => Object.hash(
    endBalance,
    subLine,
    lowestLabel,
    chart,
    Object.hashAll(rows),
  );
}

// MARK: - Mapping
PlansCashFlowTileView? plansCashFlowTile({
  required LedgerState ledger,
  required PlansCashFlow? flow,
}) {
  if (ledger.plans.isEmpty) return null;
  final spendable = spendableAccountIDs(ledger);
  if (spendable.isEmpty) return null;
  if (flow == null) return null;

  final first = flow.days.first;
  final subLine =
      '$_cashFlowSubLinePrefix${formatDayMonthShort(flow.end.date)}'
      '$_cashFlowSubLineMiddle${formatMoney(first.balance)}'
      '$_cashFlowSubLineSuffix';
  final lowestToday = flow.lowest.date == first.date
      ? _cashFlowLowestToday
      : '';
  final lowestLabel =
      '$_cashFlowLowestPrefix${formatMoney(flow.lowest.balance)}'
      '$_cashFlowLowestOn${formatDayMonthShort(flow.lowest.date)}$lowestToday';

  final rows = <PlansCashFlowRow>[];
  for (final occurrence in flow.occurrences) {
    final effect = _effect(ledger, occurrence.entry, spendable);
    rows.add(_row(occurrence, effect));
  }

  return PlansCashFlowTileView(
    endBalance: formatMoney(flow.end.balance),
    subLine: subLine,
    lowestLabel: lowestLabel,
    chart: _chart(flow),
    rows: rows,
  );
}

PlansCashFlowChart _chart(PlansCashFlow flow) {
  final balances = [for (final day in flow.days) day.balance.toDouble()];
  final axis = plansCashFlowAxis(balances);
  final lowestIndex = flow.days.indexWhere(
    (day) => day.date == flow.lowest.date,
  );
  return PlansCashFlowChart(
    balances: balances,
    todayBalance: balances.first,
    lowestIndex: lowestIndex,
    minY: axis.minY,
    maxY: axis.maxY,
    minLabel: formatWholeAmount(Decimal.parse('${axis.minY}')),
    maxLabel: formatWholeAmount(Decimal.parse('${axis.maxY}')),
    dateLabels: _dateLabels(flow),
  );
}

List<String> _dateLabels(PlansCashFlow flow) {
  final lastIndex = flow.days.length - 1;
  final indexes = [0, lastIndex ~/ 2, lastIndex];
  return [
    for (final index in indexes) formatDayMonthShort(flow.days[index].date),
  ];
}

PlansCashFlowRow _row(CashFlowOccurrence occurrence, String effect) {
  final entry = occurrence.entry;
  final kind = _amountKind(entry);
  return PlansCashFlowRow(
    key: '${occurrence.planID}$_cashFlowKeySeparator${occurrence.date}',
    name: entry.name,
    day: '${occurrence.date.day}',
    month: formatMonthShort(occurrence.date),
    amount: formatSignedMoney(entry.amount, kind: kind, symbol: false),
    kind: kind,
    effect: effect,
  );
}

AmountKind _amountKind(Entry entry) {
  if (entry.destinationID != null) return AmountKind.transfer;
  return entry.amount < Decimal.zero ? AmountKind.expense : AmountKind.income;
}

String _effect(LedgerState ledger, Entry entry, Set<String> spendable) {
  final cardName = _activeCardName(ledger, entry);
  if (cardName == null) {
    return '$_cashFlowMovesPrefix${_movedName(ledger, entry, spendable)}';
  }
  final prefix = entry.amount > Decimal.zero
      ? _cashFlowCreditedPrefix
      : _cashFlowChargedPrefix;
  return '$prefix$cardName';
}

String? _activeCardName(LedgerState ledger, Entry entry) {
  if (entry.destinationID != null) return null;
  final account = ledger.moneySources[entry.sourceID]?.asAccount;
  if (account == null) return null;
  if (!account.lifecycle.isActive || account.type != AccountType.card) {
    return null;
  }
  return account.name;
}

String _movedName(LedgerState ledger, Entry entry, Set<String> spendable) {
  final destinationID = entry.destinationID;
  final useDestination =
      !spendable.contains(entry.sourceID) &&
      destinationID != null &&
      spendable.contains(destinationID);
  return planAccountName(
    ledger,
    useDestination ? destinationID : entry.sourceID,
  );
}
