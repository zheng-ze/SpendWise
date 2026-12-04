import 'package:domain/domain.dart';
import 'package:flutter/foundation.dart' show immutable;

import 'package:spendwise/ui/format/date_format.dart';
import 'package:spendwise/ui/format/money_format.dart';
import 'package:spendwise/ui/overview/overview_account_balances_mapping.dart';
import 'package:spendwise/ui/overview/overview_constants.dart';

// MARK: - Types
sealed class OverviewSafeToSpend {
  const OverviewSafeToSpend();
}

@immutable
class OverviewSafeToSpendChoose extends OverviewSafeToSpend {
  const OverviewSafeToSpendChoose();

  @override
  bool operator ==(Object other) => other is OverviewSafeToSpendChoose;

  @override
  int get hashCode => (OverviewSafeToSpendChoose).hashCode;
}

@immutable
class OverviewSafeToSpendFigures extends OverviewSafeToSpend {
  const OverviewSafeToSpendFigures({
    required this.spendableBalance,
    required this.cardsOwed,
    required this.plannedOutflows,
    required this.amount,
    required this.note,
  });

  final String spendableBalance;
  final String cardsOwed;
  final String plannedOutflows;
  final String amount;
  final String note;

  @override
  bool operator ==(Object other) {
    return other is OverviewSafeToSpendFigures &&
        other.spendableBalance == spendableBalance &&
        other.cardsOwed == cardsOwed &&
        other.plannedOutflows == plannedOutflows &&
        other.amount == amount &&
        other.note == note;
  }

  @override
  int get hashCode =>
      Object.hash(spendableBalance, cardsOwed, plannedOutflows, amount, note);
}

// MARK: - Mapping
OverviewSafeToSpendFigures overviewSafeToSpend(SafeToSpend safeToSpend) {
  return OverviewSafeToSpendFigures(
    spendableBalance: formatMoney(safeToSpend.spendableBalance),
    cardsOwed: formatMoney(safeToSpend.cardsOwed),
    plannedOutflows: formatMoney(safeToSpend.plannedOutflows),
    amount: formatMoney(safeToSpend.amount),
    note: _note(safeToSpend.incomeAnchor),
  );
}

List<OverviewAccountChoice> overviewSpendableChoices(LedgerState state) {
  final spendable = <OverviewAccountChoice>[];
  for (final choice in overviewAccountChoices(state)) {
    if (choice.isPocket) continue;
    final account = state.moneySources[choice.id]?.asAccount;
    if (account == null || account.type == AccountType.card) continue;
    spendable.add(choice);
  }
  return spendable;
}

// MARK: - Helpers
String _note(DateTime? incomeAnchor) {
  if (incomeAnchor == null) {
    return '$overviewSafeToSpendNoteCards$overviewSafeToSpendNoteNoSalary';
  }
  final day = formatDayMonthLong(incomeAnchor);
  return '$overviewSafeToSpendNoteCards$overviewSafeToSpendNoteUntil'
      '$day$overviewSafeToSpendNoteSalary';
}
