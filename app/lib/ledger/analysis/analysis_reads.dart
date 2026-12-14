import 'package:spendwise/ledger/analysis/analysis_query.dart';
import 'package:spendwise/ledger/analysis/analysis_query_result.dart';
import 'package:spendwise/ledger/analysis/budgets/budget_detail.dart';
import 'package:spendwise/ledger/analysis/budgets/budget_forecast.dart';
import 'package:spendwise/ledger/analysis/budgets/budget_overview.dart';

abstract interface class BudgetReads {
  AnalysisQueryResult<BudgetsOverview> readBudgets({required DateTime month});

  AnalysisQueryResult<BudgetForecasts> readBudgetForecasts();

  AnalysisQueryResult<BudgetDetail> readBudgetDetail({
    required String budgetID,
    required DateTime displayedYear,
    required DateTime selectedMonth,
  });
}

abstract interface class AnalysisReads implements BudgetReads {
  AnalysisQueryResult<T> read<T>(AnalysisQuery<T> query);

  Future<void> retry();
}
