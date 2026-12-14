import 'package:domain/domain.dart';
import 'package:spendwise/ledger/analysis/analysis_query_result.dart';
import 'package:spendwise/ledger/analysis/budgets/budget_detail.dart';
import 'package:spendwise/ledger/analysis/budgets/budget_forecast.dart';
import 'package:spendwise/ledger/analysis/budgets/budget_overview.dart';
import 'package:spendwise/ledger/analysis/insights/matched_day_insights.dart';
import 'package:spendwise/ledger/analysis/summaries/month_pace.dart';
import 'package:spendwise/ledger/analysis/summaries/week_so_far.dart';
import 'package:spendwise/ledger/analysis_queries_base.dart';

// MARK: - Summaries

mixin AnalysisMixedReads on AnalysisQueriesBase {
  // MARK: - Insights

  AnalysisQueryResult<MatchedDayInsights> readMatchedDayInsights() {
    return readMixed<MatchedDayInsights>(
      'matched-day-insights',
      () => matchedDayInsights(
        items: cache.items,
        state: ledger.state,
        firstRecordMonth: firstRecordMonth(ledger.state),
        today: today,
        rules: rules,
      ),
    );
  }

  AnalysisQueryResult<WeekSoFar> readWeekSoFar() {
    return readMixed<WeekSoFar>(
      'week-so-far',
      () => weekSoFar(
        items: cache.items,
        firstRecordMonth: firstRecordMonth(ledger.state),
        today: today,
        rules: rules,
      ),
    );
  }

  AnalysisQueryResult<MonthPace> readMonthPace() {
    return readMixed<MonthPace>(
      'month-pace',
      () => monthPace(
        items: cache.items,
        firstRecordMonth: firstRecordMonth(ledger.state),
        today: today,
      ),
    );
  }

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
