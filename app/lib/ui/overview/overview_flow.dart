import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:spendwise/ui/common/base/flow_base.dart';
import 'package:spendwise/ui/overview/overview_account_balances_mapping.dart';
import 'package:spendwise/ui/overview/overview_account_picker_sheet.dart';
import 'package:spendwise/ui/overview/overview_edit_sheet.dart';
import 'package:spendwise/ui/overview/overview_pocket_picker_sheet.dart';
import 'package:spendwise/ui/overview/overview_savings_pocket_mapping.dart';
import 'package:spendwise/ui/overview/overview_screen.dart';
import 'package:spendwise/ui/overview/overview_view_model.dart';
import 'package:spendwise/ui/shell/shell_pane_host.dart';
import 'package:spendwise/ui/transactions/entry/edit_entry_presenter.dart';

// MARK: - OverviewFlow
class OverviewFlow extends FlowBase<OverviewStep> {
  const OverviewFlow({
    super.key,
    required this.onHistorySelected,
    required this.onBudgetsSelected,
    required this.onTrendsSelected,
    required this.onPlansSelected,
    required this.onAddPlanSelected,
    required this.onBudgetSelected,
  });

  final VoidCallback onHistorySelected;
  final VoidCallback onBudgetsSelected;
  final VoidCallback onTrendsSelected;
  final VoidCallback onPlansSelected;
  final VoidCallback onAddPlanSelected;
  final ValueChanged<String> onBudgetSelected;

  @override
  ConsumerState<OverviewFlow> createState() => _OverviewFlowState();
}

// MARK: - OverviewFlowState
class _OverviewFlowState extends FlowBaseState<OverviewStep, OverviewFlow> {
  @override
  void Function() subscribeToStep(void Function(OverviewStep? step) handle) =>
      ref
          .listenManual(
            overviewViewModelProvider,
            (previous, AsyncValue<OverviewViewState> next) =>
                handle(next.value?.step),
          )
          .close;

  @override
  void handleStep(BuildContext context, OverviewStep step) {
    switch (step) {
      case OverviewHistoryRequested():
        widget.onHistorySelected();
      case OverviewBudgetsRequested():
        widget.onBudgetsSelected();
      case OverviewTrendsRequested():
        widget.onTrendsSelected();
      case OverviewPlansRequested():
        widget.onPlansSelected();
      case OverviewAddPlanRequested():
        widget.onAddPlanSelected();
      case OverviewBudgetRequested(:final budgetID):
        widget.onBudgetSelected(budgetID);
      case OverviewEntryRequested(:final entryId):
        unawaited(openEditEntry(context: context, ref: ref, entryId: entryId));
      case OverviewEditOverviewRequested():
        unawaited(openEditOverview(context));
      case OverviewAccountPickerRequested(:final choices, :final chosen):
        unawaited(_chooseAccounts(context, choices, chosen));
      case OverviewSafeToSpendPickerRequested(:final choices, :final chosen):
        unawaited(_chooseSafeToSpendAccounts(context, choices, chosen));
      case OverviewPocketPickerRequested(:final groups):
        unawaited(_choosePocket(context, groups));
    }
    ref.read(overviewViewModelProvider.notifier).clearStep();
  }

  Future<void> _chooseAccounts(
    BuildContext context,
    List<OverviewAccountChoice> choices,
    Set<String> chosen,
  ) async {
    final result = await openAccountPicker(
      context,
      choices: choices,
      chosen: chosen,
    );
    if (result == null || !mounted) return;
    ref.read(overviewViewModelProvider.notifier).setChosenAccounts(result);
  }

  Future<void> _chooseSafeToSpendAccounts(
    BuildContext context,
    List<OverviewAccountChoice> choices,
    Set<String> chosen,
  ) async {
    final result = await openAccountPicker(
      context,
      choices: choices,
      chosen: chosen,
    );
    if (result == null || !mounted) return;
    final notifier = ref.read(overviewViewModelProvider.notifier);
    notifier.setSafeToSpendAccounts(result);
  }

  Future<void> _choosePocket(
    BuildContext context,
    List<OverviewPocketGroup> groups,
  ) async {
    final id = await openPocketPicker(context, groups: groups);
    if (id == null || !mounted) return;
    ref.read(overviewViewModelProvider.notifier).setSavingsPocket(id);
  }

  @override
  Widget buildRoot(BuildContext context) {
    return ShellPaneHost(
      pageBuilder: (context, presentation) => OverviewScreen(
        layoutMode: ShellPaneScope.of(context).mode,
        presentation: presentation,
      ),
    );
  }
}
