import 'package:analysis/budgets/budget_spend.dart';
import 'package:analysis/insights/completeness.dart';
import 'package:analysis/read_models/analysis_item.dart';
import 'package:analysis/read_models/first_record_month.dart';
import 'package:domain/domain.dart';
import 'package:equatable/equatable.dart';

const _monthsInYear = 12;

// MARK: - Results

class BudgetMonthSlot extends Equatable {
  const BudgetMonthSlot({
    required this.month,
    required this.spend,
    required this.recordCount,
    required this.completeness,
  });

  final YearMonth month;

  final Decimal spend;

  final int recordCount;

  final PeriodCompleteness completeness;

  @override
  List<Object?> get props => [month, spend, recordCount, completeness];
}

class BudgetDetailSummary extends Equatable {
  const BudgetDetailSummary({
    required this.categoryID,
    required this.spent,
    required this.limit,
  });

  final String? categoryID;

  final Decimal spent;

  final Decimal limit;

  Decimal get remaining => limit - spent;

  @override
  List<Object?> get props => [categoryID, spent, limit];
}

class BudgetDetail extends Equatable {
  BudgetDetail({
    required this.budgetID,
    required this.displayedYear,
    required this.selectedMonth,
    required this.summary,
    required List<BudgetMonthSlot> slots,
  }) : slots = List.unmodifiable(slots);

  final String budgetID;

  final int displayedYear;

  final YearMonth selectedMonth;

  final BudgetDetailSummary? summary;

  final List<BudgetMonthSlot> slots;

  @override
  List<Object?> get props => [
    budgetID,
    displayedYear,
    selectedMonth,
    summary,
    slots,
  ];
}

// MARK: - Projection

BudgetDetail budgetDetail({
  required LedgerView state,
  required List<AnalysisItem> items,
  required String budgetID,
  required int displayedYear,
  required YearMonth selectedMonth,
  required DateTime today,
}) {
  final budget = state.budgets[budgetID];
  if (budget == null) {
    return BudgetDetail(
      budgetID: budgetID,
      displayedYear: displayedYear,
      selectedMonth: selectedMonth,
      summary: null,
      slots: const [],
    );
  }
  final first = firstRecordMonth(state);
  final slots = [
    for (var m = 1; m <= _monthsInYear; m++)
      _slot(budget, YearMonth(displayedYear, m), items, state, first, today),
  ];
  final summary = BudgetDetailSummary(
    categoryID: budget.categoryID,
    spent: budgetSpend(budget, selectedMonth, items, state),
    limit: budget.limit,
  );

  return BudgetDetail(
    budgetID: budgetID,
    displayedYear: displayedYear,
    selectedMonth: selectedMonth,
    summary: summary,
    slots: slots,
  );
}

BudgetMonthSlot _slot(
  Budget budget,
  YearMonth month,
  List<AnalysisItem> items,
  LedgerView state,
  DateTime? first,
  DateTime today,
) {
  final window = monthWindow(DateTime.utc(month.year, month.month));
  final matching = budgetItems(budget, month, items, state);
  return BudgetMonthSlot(
    month: month,
    spend: matching.fold(Decimal.zero, (sum, item) => sum + item.amount),
    recordCount: matching.length,
    completeness: classifyPeriod(
      window: window,
      firstRecordMonth: first,
      today: today,
    ),
  );
}
