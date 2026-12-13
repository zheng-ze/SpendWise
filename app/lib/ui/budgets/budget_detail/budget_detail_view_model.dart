import 'package:domain/domain.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/boot/providers.dart';
import 'package:spendwise/ledger/analysis/analysis_query_result.dart';
import 'package:spendwise/ledger/analysis/budgets/budget_counted_entries.dart';
import 'package:spendwise/ledger/analysis/budgets/budget_detail.dart';
import 'package:spendwise/ui/budgets/budget_detail/budgets_steps.dart';
import 'package:spendwise/ui/budgets/budget_list/budgets_month.dart';
import 'package:spendwise/ui/common/base/ledger_backed_notifier.dart';
import 'package:spendwise/ui/common/base/step_emitting.dart';
import 'package:spendwise/ui/stats/helpers/trend.dart';

export 'package:spendwise/ui/budgets/budget_detail/budgets_steps.dart';

// MARK: - Chart Scale
double chartMaxY(List<Decimal> spend, List<Decimal> limit) {
  final maxAmount = [
    ...spend,
    ...limit,
  ].fold(Decimal.zero, (max, amount) => amount > max ? amount : max);
  return maxAmount > Decimal.one
      ? maxAmount.toDouble() * _chartHeadroomFactor
      : _emptyChartMaxY;
}

// MARK: - Constants
const _chartHeadroomFactor = 1.15;
const _emptyChartMaxY = 1.0;
const _overallTitle = 'Overall';
const _deletedCategoryTitle = '(category deleted)';

String? _categoryName(Budget budget, LedgerView state) {
  final categoryID = budget.categoryID;
  if (categoryID == null) return null;
  return state.categories[categoryID]?.name ?? _deletedCategoryTitle;
}

String budgetTitle(Budget budget, LedgerView state) =>
    _categoryName(budget, state) ?? _overallTitle;

// MARK: - Context
typedef BudgetDetailContext = ({
  DateTime displayedYear,
  DateTime selectedMonth,
});

// MARK: - BudgetDetailContextNotifier
class BudgetDetailContextNotifier extends Notifier<BudgetDetailContext> {
  BudgetDetailContextNotifier(this.budgetID);

  final String budgetID;

  @override
  BudgetDetailContext build() {
    final month = ref.read(budgetsMonthProvider);
    return (
      displayedYear: DateTime.utc(month.year),
      selectedMonth: startOfMonthUtc(month),
    );
  }

  void selectMonth(DateTime month) {
    state = (
      displayedYear: state.displayedYear,
      selectedMonth: startOfMonthUtc(month),
    );
  }

  void changeYear(DateTime year) {
    state = (
      displayedYear: DateTime.utc(year.year),
      selectedMonth: DateTime.utc(year.year, state.selectedMonth.month),
    );
  }
}

// MARK: - Projection
@immutable
class BudgetDetailProjection {
  const BudgetDetailProjection({
    required this.ledgerState,
    required this.displayedYear,
    required this.selectedMonth,
    required this.projection,
    required this.limit,
  });

  final LedgerView ledgerState;
  final DateTime displayedYear;
  final DateTime selectedMonth;
  final BudgetDetail projection;
  final Decimal limit;

  List<DateTime> get months => trendMonths(displayedYear, isYearRange: true);

  List<BudgetMonthSlot> get slots => projection.slots;

  double get chartMaxYValue =>
      chartMaxY([for (final slot in projection.slots) slot.spend], [limit]);

  bool belongsTo(LedgerView currentState, BudgetDetailContext context) =>
      identical(ledgerState, currentState) &&
      displayedYear == context.displayedYear &&
      selectedMonth == context.selectedMonth;
}

BudgetDetailProjection _captureProjection({
  required LedgerView ledgerState,
  required Budget budget,
  required BudgetDetail projection,
  required BudgetDetailContext context,
}) {
  final summary = projection.summary;
  if (summary == null) {
    throw StateError('Budget ${budget.id} has no detail summary.');
  }
  return BudgetDetailProjection(
    ledgerState: ledgerState,
    displayedYear: context.displayedYear,
    selectedMonth: context.selectedMonth,
    projection: projection,
    limit: summary.limit,
  );
}

// MARK: - BudgetDetailViewState
enum BudgetDetailPhase { loading, ready, failed, deleted }

class BudgetDetailViewState
    implements HasStep<BudgetDetailViewState, BudgetsStep> {
  const BudgetDetailViewState({
    required this.phase,
    required this.title,
    required this.categoryName,
    required this.deleteEntry,
    required this.ledgerState,
    required this.countedEntries,
    required this.displayedYear,
    required this.selectedMonth,
    this.projection,
    this.error,
    this.step,
  });

  final BudgetDetailPhase phase;
  final String title;
  final String? categoryName;
  final void Function(String entryID) deleteEntry;
  final LedgerView ledgerState;
  final List<BudgetCountedEntry> countedEntries;
  final DateTime displayedYear;
  final DateTime selectedMonth;
  final BudgetDetailProjection? projection;
  final Object? error;
  @override
  final BudgetsStep? step;

  Decimal get spent => budgetCountedTotal(countedEntries);

  BudgetDetailViewState copyWith({BudgetsStep? Function()? step}) {
    return BudgetDetailViewState(
      phase: phase,
      title: title,
      categoryName: categoryName,
      deleteEntry: deleteEntry,
      ledgerState: ledgerState,
      countedEntries: countedEntries,
      displayedYear: displayedYear,
      selectedMonth: selectedMonth,
      projection: projection,
      error: error,
      step: step == null ? this.step : step(),
    );
  }

  @override
  BudgetDetailViewState withStep(BudgetsStep? Function() step) =>
      copyWith(step: step);
}

// MARK: - BudgetDetailViewModel
abstract class BudgetDetailViewModel {
  void selectMonth(DateTime month);
  void changeYear(DateTime year);
  Decimal? get liveLimit;
  void requestEdit();
  void deleteBudget();
  void retry();
  void clearStep();
}

typedef _ProjectionOutcome = ({
  BudgetDetailPhase phase,
  BudgetDetailProjection? projection,
  Object? error,
});

// MARK: - BudgetDetailNotifier
class BudgetDetailNotifier extends AsyncNotifier<BudgetDetailViewState>
    with
        LedgerBackedNotifier<BudgetDetailViewState>,
        StepEmitting<BudgetDetailViewState, BudgetsStep>
    implements BudgetDetailViewModel {
  BudgetDetailNotifier(this._budgetID);

  final String _budgetID;

  BudgetsStep? _step;

  BudgetDetailProjection? _accepted;

  @override
  BudgetDetailViewState build() {
    final context = ref.watch(budgetDetailContextProvider(_budgetID));
    final queries = ref.watch(analysisQueriesProvider);
    final today = ref.watch(todayProvider);
    if (queries == null) {
      throw StateError('Budget detail requires analysis queries.');
    }
    final currentLedger = ledger;
    final ledgerState = currentLedger.state;
    final budget = ledgerState.budgets[_budgetID];
    if (budget == null) {
      _accepted = null;
      return BudgetDetailViewState(
        phase: BudgetDetailPhase.deleted,
        title: '',
        categoryName: null,
        deleteEntry: ref.read(entryCommandsProvider).deleteEntry,
        ledgerState: ledgerState,
        countedEntries: const [],
        displayedYear: context.displayedYear,
        selectedMonth: context.selectedMonth,
        step: _step,
      );
    }

    final result = queries.readBudgetDetail(
      budgetID: _budgetID,
      displayedYear: context.displayedYear,
      selectedMonth: context.selectedMonth,
    );
    final outcome = _resolveProjection(
      result: result,
      revision: currentLedger.revision,
      ledgerState: ledgerState,
      budget: budget,
      context: context,
      today: today,
    );
    final categoryName = _categoryName(budget, ledgerState);
    final title = budgetTitle(budget, ledgerState);
    return BudgetDetailViewState(
      phase: outcome.phase,
      title: title,
      categoryName: categoryName,
      deleteEntry: ref.read(entryCommandsProvider).deleteEntry,
      ledgerState: ledgerState,
      countedEntries: budgetCountedEntries(
        budget,
        YearMonth.fromUtc(context.selectedMonth),
        ledgerState,
      ),
      displayedYear: context.displayedYear,
      selectedMonth: context.selectedMonth,
      projection: outcome.projection,
      error: outcome.error,
      step: _step,
    );
  }

  _ProjectionOutcome _resolveProjection({
    required AnalysisQueryResult<BudgetDetail> result,
    required int revision,
    required LedgerView ledgerState,
    required Budget budget,
    required BudgetDetailContext context,
    required DateTime today,
  }) {
    final detail = result.value;
    final coherent =
        result.state == AnalysisQueryState.ready &&
        result.sourceRevision == revision;

    if (coherent && detail != null) {
      try {
        final accepted = _captureProjection(
          ledgerState: ledgerState,
          budget: budget,
          projection: detail,
          context: context,
        );
        _accepted = accepted;
        return (
          phase: BudgetDetailPhase.ready,
          projection: accepted,
          error: null,
        );
      } on Object catch (reason) {
        return (
          phase: BudgetDetailPhase.failed,
          projection: _retainedFor(context, ledgerState),
          error: reason,
        );
      }
    }

    final retained = _retainedFor(context, ledgerState);
    if (result.state == AnalysisQueryState.failed) {
      return (
        phase: BudgetDetailPhase.failed,
        projection: retained,
        error: result.failure,
      );
    }
    return (
      phase: BudgetDetailPhase.loading,
      projection: retained,
      error: null,
    );
  }

  BudgetDetailProjection? _retainedFor(
    BudgetDetailContext context,
    LedgerView currentState,
  ) {
    final accepted = _accepted;
    if (accepted == null) return null;
    return accepted.belongsTo(currentState, context) ? accepted : null;
  }

  @override
  void selectMonth(DateTime month) => ref
      .read(budgetDetailContextProvider(_budgetID).notifier)
      .selectMonth(month);

  @override
  void changeYear(DateTime year) => ref
      .read(budgetDetailContextProvider(_budgetID).notifier)
      .changeYear(year);

  @override
  void retry() => ref.read(analysisQueriesProvider)?.retry();

  @override
  Decimal? get liveLimit => ledger.state.budgets[_budgetID]?.limit;

  @override
  void requestEdit() {
    if (liveLimit == null) return;
    _step = BudgetEditRequested();
    emitStep(BudgetEditRequested());
  }

  @override
  void deleteBudget() {
    if (!ref.mounted || liveLimit == null) return;
    ref.read(budgetCommandsProvider).deleteBudget(_budgetID);
  }

  @override
  void clearStep() {
    _step = null;
    super.clearStep();
  }
}

// MARK: - Constants
final budgetDetailContextProvider = NotifierProvider.autoDispose
    .family<BudgetDetailContextNotifier, BudgetDetailContext, String>(
      BudgetDetailContextNotifier.new,
    );

final budgetDetailViewModelProvider = AsyncNotifierProvider.autoDispose
    .family<BudgetDetailNotifier, BudgetDetailViewState, String>(
      BudgetDetailNotifier.new,
    );
