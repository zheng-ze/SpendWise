import 'package:spendwise/ledger/analysis/budgets/budget_forecast.dart';
import 'package:spendwise/ui/overview/overview_constants.dart';

String? budgetWatchHeadline(BudgetForecasts forecasts) {
  if (!forecasts.hasBaseline) return null;
  final overCount = forecasts.overCount;
  if (overCount == 0) return overviewBudgetWatchHeadlineNone;
  if (overCount == 1) return overviewBudgetWatchHeadlineOne;
  return '$overCount$overviewBudgetWatchHeadlineManySuffix';
}
