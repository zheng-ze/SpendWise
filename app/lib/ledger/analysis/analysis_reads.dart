import 'package:spendwise/ledger/analysis/analysis_query.dart';
import 'package:spendwise/ledger/analysis/analysis_query_result.dart';
import 'package:spendwise/ledger/analysis/budgets/budget_detail.dart';
import 'package:spendwise/ledger/analysis/budgets/budget_forecast.dart';
import 'package:spendwise/ledger/analysis/budgets/budget_overview.dart';
import 'package:spendwise/ledger/analysis/insights/matched_day_insights.dart';
import 'package:spendwise/ledger/analysis/summaries/month_pace.dart';
import 'package:spendwise/ledger/analysis/summaries/week_so_far.dart';

abstract interface class InsightReads {
  AnalysisQueryResult<MatchedDayInsights> readMatchedDayInsights();

  AnalysisQueryResult<WeekSoFar> readWeekSoFar();

  AnalysisQueryResult<MonthPace> readMonthPace();
}

abstract interface class BudgetReads {
  AnalysisQueryResult<BudgetsOverview> readBudgets({required DateTime month});

  AnalysisQueryResult<BudgetForecasts> readBudgetForecasts();

  AnalysisQueryResult<BudgetDetail> readBudgetDetail({
    required String budgetID,
    required DateTime displayedYear,
    required DateTime selectedMonth,
  });
}

abstract interface class AnalysisReads implements InsightReads, BudgetReads {
  AnalysisQueryResult<T> read<T>(AnalysisQuery<T> query);

  Future<void> retry();
}
