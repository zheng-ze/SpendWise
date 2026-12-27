import 'package:spendwise/ui/budgets/budget_list/budgets_list_view_model.dart';

import '../../support/view_model_failure_probe.dart';

void main() {
  testFailedBuildIsNotRetried('Budgets list', budgetsListViewModelProvider);
  testMissingQueriesFailDescriptively(
    'Budgets list',
    budgetsListViewModelProvider,
  );
}
