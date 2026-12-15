import 'package:analysis/read_models/safe_to_spend.dart';
import 'package:equatable/equatable.dart';
import 'package:spendwise/ui/format/date_format.dart';
import 'package:spendwise/ui/format/money_format.dart';
import 'package:spendwise/ui/overview/overview_constants.dart';

sealed class OverviewSafeToSpend {
  const OverviewSafeToSpend();
}

class OverviewSafeToSpendNoAccount extends OverviewSafeToSpend with Equatable {
  const OverviewSafeToSpendNoAccount();

  @override
  List<Object?> get props => [];
}

class OverviewSafeToSpendFigures extends OverviewSafeToSpend with Equatable {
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
  List<Object?> get props => [
    spendableBalance,
    cardsOwed,
    plannedOutflows,
    amount,
    note,
  ];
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

// MARK: - Helpers
String _note(DateTime? incomeAnchor) {
  if (incomeAnchor == null) {
    return '$overviewSafeToSpendNoteCards$overviewSafeToSpendNoteNoSalary';
  }
  final day = formatDayMonthLong(incomeAnchor);
  return '$overviewSafeToSpendNoteCards$overviewSafeToSpendNoteUntil'
      '$day$overviewSafeToSpendNoteSalary';
}
