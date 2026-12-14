import 'package:spendwise/ui/overview/overview_account_balances_mapping.dart';
import 'package:spendwise/ui/overview/overview_savings_pocket_mapping.dart';

// MARK: - Steps
sealed class OverviewStep {
  const OverviewStep();
}

class OverviewHistoryRequested extends OverviewStep {}

class OverviewBudgetsRequested extends OverviewStep {}

class OverviewTrendsRequested extends OverviewStep {}

class OverviewBudgetRequested extends OverviewStep {
  OverviewBudgetRequested(this.budgetID);

  final String budgetID;
}

class OverviewEditOverviewRequested extends OverviewStep {}

class OverviewAccountPickerRequested extends OverviewStep {
  const OverviewAccountPickerRequested({
    required this.choices,
    required this.chosen,
  });

  final List<OverviewAccountChoice> choices;
  final Set<String> chosen;
}

class OverviewPocketPickerRequested extends OverviewStep {
  const OverviewPocketPickerRequested({required this.groups});

  final List<OverviewPocketGroup> groups;
}

class OverviewPlansRequested extends OverviewStep {}

class OverviewAddPlanRequested extends OverviewStep {}

class OverviewEntryRequested extends OverviewStep {
  OverviewEntryRequested(this.entryId);

  final String entryId;
}
