import 'package:spendwise/ui/budgets/budget_detail/budget_detail_screen.dart';
import 'package:spendwise/ui/common/navigation/app_page_route.dart';

class BudgetDetailRoute extends AppPageRoute<Object?> {
  BudgetDetailRoute({required String budgetID})
    : super(builder: (_) => BudgetDetailScreen(budgetID: budgetID));
}
