import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:spendwise/ui/common/base/flow_base.dart';
import 'package:spendwise/ui/overview/overview_account_balances_mapping.dart';
import 'package:spendwise/ui/overview/overview_account_picker_sheet.dart';
import 'package:spendwise/ui/overview/overview_edit_sheet.dart';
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
    required this.onBudgetSelected,
  });

  final VoidCallback onHistorySelected;
  final VoidCallback onBudgetsSelected;
  final VoidCallback onTrendsSelected;
  final VoidCallback onPlansSelected;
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
      case OverviewBudgetRequested(:final budgetID):
        widget.onBudgetSelected(budgetID);
      case OverviewEntryRequested(:final entryId):
        unawaited(openEditEntry(context: context, ref: ref, entryId: entryId));
      case OverviewEditOverviewRequested():
        unawaited(openEditOverview(context));
      case OverviewAccountPickerRequested(:final choices, :final chosen):
        unawaited(_chooseAccounts(context, choices, chosen));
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
