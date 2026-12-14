import 'package:spendwise/ledger/analysis/analysis_query.dart';
import 'package:spendwise/ledger/analysis/budgets/budget_forecast.dart';

class BudgetForecastsQuery extends ItemsQuery<BudgetForecasts> {
  const BudgetForecastsQuery();

  @override
  BudgetForecasts evaluate(ItemsInput input) {
    return budgetForecasts(
      state: input.ledger,
      items: input.items,
      firstRecordMonth: input.firstRecord,
      today: input.today,
    );
  }
}
