import 'package:spendwise/ui/budgets/budget_list/budgets_month.dart';

class FixedBudgetsMonthChoice extends BudgetsMonthChoiceNotifier {
  FixedBudgetsMonthChoice(this.month);

  final DateTime? month;

  @override
  DateTime? build() => month;
}
