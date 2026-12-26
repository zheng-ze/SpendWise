import 'dart:async';

import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/boot/clock_providers.dart';
import 'package:spendwise/boot/ledger_backed_notifier.dart';
import 'package:spendwise/boot/overview_preferences.dart';
import 'package:spendwise/boot/providers.dart';
import 'package:spendwise/ui/common/base/step_channel.dart';
import 'package:spendwise/ui/overview/overview_account_balances_mapping.dart';
import 'package:spendwise/ui/overview/overview_notices.dart';
import 'package:spendwise/ui/overview/overview_notices_view_model.dart';
import 'package:spendwise/ui/overview/overview_savings_pocket_mapping.dart';
import 'package:spendwise/ui/overview/overview_steps.dart';

abstract class OverviewViewModel {
  void retryReads();
  void requestHistory();
  void requestBudgets();
  void requestTrends();
  void requestEditOverview();
  void requestAccountPicker();
  void setChosenAccounts(Set<String> ids);
  void requestPlans();
  void requestAddPlan();
  void requestPocketPicker();
  void setSavingsPocket(String id);
  void openEntry(String id);
  void openBudget(String budgetID);
  void runNoticeAction(OverviewNoticeAction action);
}

class OverviewNotifier extends AsyncNotifier<DateTime>
    with LedgerBackedNotifier<DateTime>, StepEmitter<OverviewStep>
    implements OverviewViewModel {
  @override
  DateTime build() {
    requireLedgerSession(ref.watch(ledgerSessionProvider), runtimeType);
    requireReads(ref.watch(analysisQueriesProvider), runtimeType);
    ref.listen(planNoticeDismissalsProvider, (_, _) {});
    return ref.watch(todayProvider);
  }

  @override
  void retryReads() => ref.read(analysisQueriesProvider)?.retry();

  @override
  void requestHistory() => emitStep(OverviewHistoryRequested());

  @override
  void requestBudgets() => emitStep(OverviewBudgetsRequested());

  @override
  void requestTrends() => emitStep(OverviewTrendsRequested());

  @override
  void requestEditOverview() => emitStep(OverviewEditOverviewRequested());

  @override
  void requestAccountPicker() {
    final choices = overviewAccountChoices(ledger.state);
    final chosen = ref.read(chosenAccountIDsProvider);
    emitStep(OverviewAccountPickerRequested(choices: choices, chosen: chosen));
  }

  @override
  void setChosenAccounts(Set<String> ids) {
    unawaited(ref.read(overviewPreferencesProvider).setChosenAccounts(ids));
  }

  @override
  void requestPlans() => emitStep(OverviewPlansRequested());

  @override
  void requestAddPlan() => emitStep(OverviewAddPlanRequested());

  @override
  void requestPocketPicker() {
    emitStep(
      OverviewPocketPickerRequested(groups: overviewPocketGroups(ledger.state)),
    );
  }

  @override
  void setSavingsPocket(String id) {
    unawaited(ref.read(overviewPreferencesProvider).setSavingsPocket(id));
  }

  @override
  void openEntry(String id) {
    final isActive =
        ref.read(ledgerSessionProvider)?.ledger.state.entries.containsKey(id) ??
        false;
    if (!isActive) return;
    emitStep(OverviewEntryRequested(id));
  }

  @override
  void openBudget(String budgetID) {
    final exists =
        ref
            .read(ledgerSessionProvider)
            ?.ledger
            .state
            .budgets
            .containsKey(budgetID) ??
        false;
    if (!exists) return;
    emitStep(OverviewBudgetRequested(budgetID));
  }

  @override
  void runNoticeAction(OverviewNoticeAction action) {
    switch (action) {
      case OverviewNoticeAction.reviewPlans:
        requestPlans();
      case OverviewNoticeAction.dismissPlans:
        _dismissBlockedPlans();
    }
  }

  void _dismissBlockedPlans() {
    final blocked = ledger.state.blockedPlans(today: ref.read(todayProvider));
    final keys = blocked.map(planNoticeKey);
    ref.read(planNoticeDismissalsProvider.notifier).dismiss(keys);
  }
}

final AsyncNotifierProvider<OverviewNotifier, DateTime>
overviewViewModelProvider =
    AsyncNotifierProvider.autoDispose<OverviewNotifier, DateTime>(
      OverviewNotifier.new,
      retry: (_, _) => null,
    );
