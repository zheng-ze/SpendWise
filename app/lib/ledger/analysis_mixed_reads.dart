import 'package:domain/domain.dart';
import 'package:spendwise/ledger/analysis/analysis_query_result.dart';
import 'package:spendwise/ledger/analysis/budgets/budget_detail.dart';
import 'package:spendwise/ledger/analysis/budgets/budget_forecast.dart';
import 'package:spendwise/ledger/analysis/budgets/budget_overview.dart';
import 'package:spendwise/ledger/analysis_queries_base.dart';

// MARK: - Summaries

mixin AnalysisMixedReads on AnalysisQueriesBase {
  // MARK: - Insights

  // MARK: - Budgets

  AnalysisQueryResult<BudgetsOverview> readBudgets({required DateTime month}) {
    final anchor = monthWindow(month).start;
    return readMixed<BudgetsOverview>(
      'budgets|${anchor.toIso8601String()}',
      () => budgetsOverview(
        state: ledger.state,
        items: cache.items,
        month: YearMonth(anchor.year, anchor.month),
        today: today,
      ),
    );
  }

  AnalysisQueryResult<BudgetForecasts> readBudgetForecasts() {
    return readMixed<BudgetForecasts>(
      'budget-forecasts',
      () => budgetForecasts(
        state: ledger.state,
        items: cache.items,
        firstRecordMonth: firstRecordMonth(ledger.state),
        today: today,
      ),
    );
  }

  AnalysisQueryResult<BudgetDetail> readBudgetDetail({
    required String budgetID,
    required DateTime displayedYear,
    required DateTime selectedMonth,
  }) {
    final id = normalizedID(budgetID);
    final year = startOfDayUtc(displayedYear).year;
    final anchor = monthWindow(selectedMonth).start;
    return readMixed<BudgetDetail>(
      'budget-detail|$id|$year|${anchor.toIso8601String()}',
      () => budgetDetail(
        state: ledger.state,
        items: cache.items,
        budgetID: id,
        displayedYear: year,
        selectedMonth: YearMonth(anchor.year, anchor.month),
        today: today,
      ),
    );
  }
}
