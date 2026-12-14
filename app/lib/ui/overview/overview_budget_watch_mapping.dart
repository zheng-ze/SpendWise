import 'package:domain/domain.dart';
import 'package:spendwise/ledger/analysis/budgets/budget_forecast.dart';
import 'package:spendwise/ledger/analysis/budgets/budget_overview.dart';
import 'package:spendwise/ui/budgets/budget_list/budget_list_cards.dart';
import 'package:spendwise/ui/overview/overview_budget_watch_headline.dart';
import 'package:spendwise/ui/overview/overview_row_types.dart';

// MARK: - Constants
const _budgetWatchRowLimit = 3;

// MARK: - Mapping
OverviewBudgetWatch overviewBudgetWatch(
  BudgetsOverview overview,
  BudgetForecasts forecasts,
  LedgerView ledger,
) {
  final cards = budgetListCards(
    overview.categoryBudgets.take(_budgetWatchRowLimit),
    ledger,
    forecasts: forecasts,
    copy: BudgetForecastCopy.budgetWatch,
  );
  return OverviewBudgetWatch(
    cards: cards,
    headline: budgetWatchHeadline(forecasts),
  );
}
