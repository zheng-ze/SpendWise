import 'package:analysis/analysis_query.dart';
import 'package:analysis/budgets/budget_overview.dart';
import 'package:domain/domain.dart';

class BudgetsQuery extends ItemsQuery<BudgetsOverview> {
  BudgetsQuery({required DateTime month}) : month = monthWindow(month).start;

  final DateTime month;

  @override
  BudgetsOverview evaluate(ItemsInput input) {
    return budgetsOverview(
      state: input.ledger,
      items: input.items,
      month: YearMonth(month.year, month.month),
      today: input.today,
    );
  }

  @override
  List<Object?> get props => [month];
}
