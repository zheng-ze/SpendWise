import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:spendwise/boot/clock_providers.dart';
import 'package:spendwise/boot/command_providers.dart';
import 'package:spendwise/boot/ledger_backed_notifier.dart';
import 'package:spendwise/boot/ledger_providers.dart';
import 'package:spendwise/ui/common/base/step_channel.dart';
import 'package:spendwise/ui/common/pickers/recurrence_picker.dart';
import 'package:spendwise/ui/common/plans/plan_projection.dart';
import 'package:spendwise/ui/format/analysis_bucket_name.dart';
import 'package:spendwise/ui/format/date_format.dart';
import 'package:spendwise/ui/format/money_format.dart';

const _endedLabel = 'Ended';
const _notYetLabel = 'Not yet';
const _neverLabel = 'Never';
const _categoryRowLabel = 'Category';
const _destinationRowLabel = 'To';

sealed class PlanDetailStep;

class PlanEditRequested extends PlanDetailStep;

class PlanDeleteRequested extends PlanDetailStep;

enum PlanDetailPhase { shown, deleted }

typedef PlanDetailRow = ({String label, String value});

class PlanDetailViewState {
  const new({
    required this.phase,
    required this.name,
    required this.amount,
    required this.kind,
    required this.frequencyLabel,
    required this.next,
    required this.account,
    required this.relationRow,
    required this.started,
    required this.lastAdded,
    required this.ends,
  });

  factory deleted() {
    return PlanDetailViewState(
      phase: PlanDetailPhase.deleted,
      name: '',
      amount: Decimal.zero,
      kind: AmountKind.expense,
      frequencyLabel: '',
      next: '',
      account: '',
      relationRow: (label: _categoryRowLabel, value: ''),
      started: '',
      lastAdded: '',
      ends: '',
    );
  }

  final PlanDetailPhase phase;
  final String name;
  final Decimal amount;
  final AmountKind kind;
  final String frequencyLabel;
  final String next;
  final String account;
  final PlanDetailRow relationRow;
  final String started;
  final String lastAdded;
  final String ends;
}

PlanDetailRow _relationRow(EntryTemplate template, LedgerView ledgerState) {
  final destinationID = template.destinationID;
  if (destinationID != null) {
    return (
      label: _destinationRowLabel,
      value: planAccountName(ledgerState, destinationID),
    );
  }
  final categoryName = ledgerState.categories[template.categoryID]?.name;
  return (label: _categoryRowLabel, value: categoryName ?? uncategorizedName);
}

PlanDetailViewState _shownState(
  RecurringPlan plan,
  LedgerView ledgerState,
  DateTime today,
) {
  final template = plan.template;
  final nextDate = plan.nextOccurrence(onOrAfter: today);
  final lastAdded = lastAddedDate(plan);
  final endDate = plan.endDate;

  return PlanDetailViewState(
    phase: PlanDetailPhase.shown,
    name: template.name,
    amount: template.amount,
    kind: planAmountKind(template),
    frequencyLabel: plan.frequency.addLabel,
    next: nextDate == null ? _endedLabel : formatEntryDate(nextDate),
    account: planAccountName(ledgerState, template.sourceID),
    relationRow: _relationRow(template, ledgerState),
    started: formatEntryDate(plan.anchor),
    lastAdded: lastAdded == null ? _notYetLabel : formatEntryDate(lastAdded),
    ends: endDate == null ? _neverLabel : formatEntryDate(endDate),
  );
}

class PlanDetailNotifier extends AsyncNotifier<PlanDetailViewState>
    with
        LedgerBackedNotifier<PlanDetailViewState>,
        StepEmitter<PlanDetailStep> {
  new(this._planID);

  final String _planID;

  @override
  PlanDetailViewState build() {
    ref.watch(ledgerReadsProvider);
    final currentLedger = ledger;
    final today = ref.watch(todayProvider);
    currentLedger.addListener(_onLedgerChanged);
    ref.onDispose(() => currentLedger.removeListener(_onLedgerChanged));
    return _viewState(today);
  }

  void _onLedgerChanged() =>
      state = AsyncData(_viewState(ref.read(todayProvider)));

  PlanDetailViewState _viewState(DateTime today) {
    final ledgerState = ledger.state;
    final plan = ledgerState.plans[_planID];
    if (plan == null) return PlanDetailViewState.deleted();
    return _shownState(plan, ledgerState, today);
  }

  bool get _planExists => ledger.state.plans.containsKey(_planID);

  void requestEdit() {
    if (!_planExists) return;
    emitStep(PlanEditRequested());
  }

  void requestDelete() {
    if (!_planExists) return;
    emitStep(PlanDeleteRequested());
  }

  void deletePlan() {
    if (!ref.mounted || !_planExists) return;
    ref.read(planCommandsProvider).deletePlan(_planID);
  }
}

final AsyncNotifierProviderFamily<
  PlanDetailNotifier,
  PlanDetailViewState,
  String
>
planDetailViewModelProvider = AsyncNotifierProvider.autoDispose
    .family<PlanDetailNotifier, PlanDetailViewState, String>(
      PlanDetailNotifier.new,
      retry: (_, _) => null,
    );
