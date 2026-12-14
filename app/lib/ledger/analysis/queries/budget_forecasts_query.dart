import 'package:domain/domain.dart';
import 'package:spendwise/ledger/analysis/analysis_query.dart';
import 'package:spendwise/ledger/analysis/budgets/budget_forecast.dart';

class BudgetForecastsQuery extends ItemsQuery<BudgetForecasts> {
  const BudgetForecastsQuery();

  @override
  BudgetForecasts evaluate(ItemsInput input) {
    return budgetForecasts(
      state: input.ledger,
      items: input.items,
      firstRecordMonth: firstRecordMonth(input.ledger),
      today: input.today,
    );
  }

  @override
  List<Object?> get props => [];
}
