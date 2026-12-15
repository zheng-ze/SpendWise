import 'package:analysis/read_models/analysis_item.dart';
import 'package:domain/domain.dart';

bool _isMonthExpense(AnalysisItem item, DateRange window) =>
    window.contains(item.date) && item.kind == CategoryKind.expense;

bool _budgetMatches(Budget budget, AnalysisItem item, LedgerView state) {
  if (budget.categoryID == null) return true;

  final bucketID = item.bucketID;
  if (bucketID == budget.categoryID) return true;
  if (bucketID == null) return false;
  return state.categories[bucketID]?.parentID == budget.categoryID;
}

// MARK: - Spending

bool budgetCountsItem(
  Budget budget,
  YearMonth month,
  AnalysisItem item,
  LedgerView state,
) =>
    _isMonthExpense(item, monthWindow(DateTime.utc(month.year, month.month))) &&
    _budgetMatches(budget, item, state);

List<AnalysisItem> budgetItems(
  Budget budget,
  YearMonth month,
  List<AnalysisItem> items,
  LedgerView state,
) => [
  for (final item in items)
    if (budgetCountsItem(budget, month, item, state)) item,
];

Decimal budgetSpend(
  Budget budget,
  YearMonth month,
  List<AnalysisItem> items,
  LedgerView state,
) => budgetItems(
  budget,
  month,
  items,
  state,
).fold(Decimal.zero, (sum, item) => sum + item.amount);

Decimal monthExpenseSpend(YearMonth month, List<AnalysisItem> items) {
  final window = monthWindow(DateTime.utc(month.year, month.month));

  return items
      .where((item) => _isMonthExpense(item, window))
      .fold(Decimal.zero, (sum, item) => sum + item.amount);
}

Decimal? derivedAllSpendingCap(
  Iterable<Budget> categoryBudgets,
  LedgerView state,
) {
  if (categoryBudgets.isEmpty) return null;
  final budgeted = {for (final b in categoryBudgets) b.categoryID};
  final topLevel = categoryBudgets.where(
    (b) => !budgeted.contains(state.categories[b.categoryID]?.parentID),
  );
  return topLevel.fold<Decimal>(Decimal.zero, (sum, b) => sum + b.limit);
}
