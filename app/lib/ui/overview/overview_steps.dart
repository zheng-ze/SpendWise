import 'package:spendwise/ui/overview/overview_account_balances_mapping.dart';
import 'package:spendwise/ui/overview/overview_savings_pocket_mapping.dart';

sealed class OverviewStep {
  const new();
}

class OverviewHistoryRequested extends OverviewStep;

class OverviewBudgetsRequested extends OverviewStep;

class OverviewTrendsRequested extends OverviewStep;

class OverviewBudgetRequested extends OverviewStep {
  new(this.budgetID);

  final String budgetID;
}

class OverviewEditOverviewRequested extends OverviewStep;

class OverviewAccountPickerRequested extends OverviewStep {
  const new({required this.choices, required this.chosen});

  final List<OverviewAccountChoice> choices;
  final Set<String> chosen;
}

class OverviewPocketPickerRequested extends OverviewStep {
  const new({required this.groups});

  final List<OverviewPocketGroup> groups;
}

class OverviewPlansRequested extends OverviewStep;

class OverviewAddPlanRequested extends OverviewStep;

class OverviewEntryRequested extends OverviewStep {
  new(this.entryId);

  final String entryId;
}
