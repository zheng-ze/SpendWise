import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:spendwise/boot/providers.dart';
import 'package:spendwise/ui/common/base/ledger_backed_notifier.dart';
import 'package:spendwise/ui/common/base/step_emitting.dart';
import 'package:spendwise/ui/common/pickers/recurrence_picker.dart';
import 'package:spendwise/ui/format/date_format.dart';
import 'package:spendwise/ui/format/money_format.dart';
import 'package:spendwise/ui/plans/plan_list/plan_attention.dart';
import 'package:spendwise/ui/plans/plan_list/plan_selection.dart';
import 'package:spendwise/ui/plans/plan_projection.dart';

// MARK: - Constants
const _needsAttentionLabel = 'Needs attention';

// MARK: - Helpers

List<RecurringPlan> sortedPlans(List<RecurringPlan> plans, DateTime now) {
  final sorted = [...plans];
  sorted.sort((a, b) {
    final aNext = a.nextOccurrence(onOrAfter: now);
    final bNext = b.nextOccurrence(onOrAfter: now);

    final dateComparison = switch ((aNext, bNext)) {
      (null, null) => 0,
      (null, _) => 1,
      (_, null) => -1,
      (final aDate?, final bDate?) => aDate.compareTo(bDate),
    };
    if (dateComparison != 0) return dateComparison;

    return a.template.name.compareTo(b.template.name);
  });
  return sorted;
}

String planCountLabel(int count) => count == 1 ? '1 plan' : '$count plans';

PlanRowView _planRow(
  RecurringPlan plan,
  LedgerView state,
  DateTime today,
  Set<String> blockedIDs,
) {
  final template = plan.template;
  final next = plan.nextOccurrence(onOrAfter: today);
  final kind = planAmountKind(template);
  final place = blockedIDs.contains(plan.id)
      ? _needsAttentionLabel
      : planAccountName(state, template.sourceID);
  final nextDate = next == null
      ? null
      : (day: '${next.day}', month: formatMonthShort(next));
  return PlanRowView(
    id: plan.id,
    name: template.name,
    nextDate: nextDate,
    caption: '${addFrequencyLabels[plan.frequency]} / $place',
    amount: formatSignedMoney(template.amount, kind: kind, symbol: false),
    kind: kind,
  );
}

// MARK: - PlanRowView
class PlanRowView {
  const PlanRowView({
    required this.id,
    required this.name,
    required this.nextDate,
    required this.caption,
    required this.amount,
    required this.kind,
  });

  final String id;
  final String name;
  final ({String day, String month})? nextDate;
  final String caption;
  final String amount;
  final AmountKind kind;
}

// MARK: - Steps
sealed class PlanListStep {}

class PlanAttentionEditRequested extends PlanListStep {
  PlanAttentionEditRequested(this.planID);

  final String planID;
}

class PlanAttentionDeleteRequested extends PlanListStep {
  PlanAttentionDeleteRequested(this.planID);

  final String planID;
}

// MARK: - PlanListViewState
class PlanListViewState implements HasStep<PlanListViewState, PlanListStep> {
  const PlanListViewState({
    required this.rows,
    required this.countLabel,
    this.notices = const [],
    this.step,
  });

  final List<PlanRowView> rows;
  final String countLabel;
  final List<PlanAttentionNotice> notices;
  @override
  final PlanListStep? step;

  @override
  PlanListViewState withStep(PlanListStep? Function() step) =>
      PlanListViewState(
        rows: rows,
        countLabel: countLabel,
        notices: notices,
        step: step(),
      );
}

// MARK: - PlanListViewModel
abstract class PlanListViewModel {
  void selectPlan(String id);
  void runAttentionAction(String planID, PlanAttentionAction action);
  void deletePlan(String planID);
  void clearStep();
}

// MARK: - PlanListNotifier
class PlanListNotifier extends AsyncNotifier<PlanListViewState>
    with
        LedgerBackedNotifier<PlanListViewState>,
        StepEmitting<PlanListViewState, PlanListStep>
    implements PlanListViewModel {
  @override
  PlanListViewState build() {
    final currentLedger = ledger;
    final today = ref.watch(todayProvider);
    currentLedger.addListener(_onLedgerChanged);
    ref.onDispose(() => currentLedger.removeListener(_onLedgerChanged));
    return _viewState(today);
  }

  void _onLedgerChanged() =>
      state = AsyncData(_viewState(ref.read(todayProvider)));

  PlanListViewState _viewState(DateTime today) {
    final ledgerState = ledger.state;
    final plans = sortedPlans(ledgerState.plans.values.toList(), today);
    final blocked = ledgerState.blockedPlans(today: today);
    final blockedIDs = {for (final item in blocked) item.planID};
    return PlanListViewState(
      rows: [
        for (final plan in plans)
          _planRow(plan, ledgerState, today, blockedIDs),
      ],
      countLabel: planCountLabel(plans.length),
      notices: planAttentionNotices(ledgerState, blocked),
      step: state.value?.step,
    );
  }

  @override
  void selectPlan(String id) =>
      ref.read(selectedPlanProvider.notifier).select(id);

  @override
  void runAttentionAction(String planID, PlanAttentionAction action) {
    final today = ref.read(todayProvider);
    final blocked = ledger.state
        .blockedPlans(today: today)
        .where((item) => item.planID == planID)
        .firstOrNull;
    if (blocked == null) return;

    switch (action) {
      case PlanAttentionAction.restore:
        _restoreAndSweep(blocked, today);
      case PlanAttentionAction.changeCategory:
        emitStep(PlanAttentionEditRequested(planID));
      case PlanAttentionAction.deletePlan:
        emitStep(PlanAttentionDeleteRequested(planID));
    }
  }

  void _restoreAndSweep(BlockedPlan blocked, DateTime today) {
    final restoreID = blocked.restoreID;
    if (restoreID == null) return;

    switch (blocked.cause) {
      case PlanBlockCause.categoryInBin:
        ref.read(categoryCommandsProvider).restoreCategory(restoreID);
      case PlanBlockCause.holderInBin:
        _restoreHolder(restoreID);
      case PlanBlockCause.zeroAmount ||
          PlanBlockCause.categoryUnavailable ||
          PlanBlockCause.categoryKindMismatch ||
          PlanBlockCause.holderUnavailable:
        return;
    }
    ref.read(planCommandsProvider).resolvePlans(today);
  }

  void _restoreHolder(String restoreID) {
    final holder = ledger.state.moneySources[restoreID];
    if (holder?.asAccount != null) {
      ref.read(accountCommandsProvider).restoreAccount(restoreID);
      return;
    }
    ref.read(accountCommandsProvider).restorePocket(restoreID);
  }

  @override
  void deletePlan(String planID) {
    ref.read(planCommandsProvider).deletePlan(planID);
    final selection = ref.read(selectedPlanProvider.notifier);
    if (ref.read(selectedPlanProvider) == planID) selection.clear();
  }
}

// MARK: - Constants
final planListViewModelProvider =
    AsyncNotifierProvider.autoDispose<PlanListNotifier, PlanListViewState>(
      PlanListNotifier.new,
      retry: (_, _) => null,
    );
