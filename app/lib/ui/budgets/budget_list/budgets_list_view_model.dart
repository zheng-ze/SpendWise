import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/settings/display_preferences.dart';
import 'package:spendwise/settings/display_preferences_providers.dart';
import 'package:spendwise/ui/format/money_format.dart';

import 'package:spendwise/boot/providers.dart';
import 'package:spendwise/ledger/analysis/budgets/budget_forecast.dart';
import 'package:spendwise/ledger/analysis/budgets/budget_overview.dart';
import 'package:spendwise/ui/budgets/budget_list/budget_list_cards.dart';
import 'package:spendwise/ui/budgets/budget_list/budgets_month.dart';
import 'package:spendwise/ui/budgets/budget_detail/budget_detail_view_model.dart';
import 'package:spendwise/ui/budgets/budget_list/budget_selection.dart';
import 'package:spendwise/ui/common/base/ledger_backed_notifier.dart';
import 'package:spendwise/ui/common/base/step_emitting.dart';

typedef BudgetListSummary = ({
  String? budgetID,
  String remaining,
  String caption,
  String spent,
  BudgetAllowanceNote? allowance,
  BudgetTrackMarks? marks,
  bool overLimit,
  BudgetRowForecast? forecast,
  bool showsForecastLegend,
  bool legendForecast,
  bool legendLimit,
});

// MARK: - BudgetsListViewState
class BudgetsListViewState
    implements HasStep<BudgetsListViewState, BudgetsStep> {
  const BudgetsListViewState({
    this.overview,
    this.cards = const [],
    this.forecasts,
    this.error,
    this.chartColours = ChartColours.categoryColours,
    this.selectedBudgetID,
    this.step,
  });

  final BudgetsOverview? overview;
  final List<BudgetListCard> cards;
  final BudgetForecasts? forecasts;
  final Object? error;
  final ChartColours chartColours;
  final String? selectedBudgetID;
  @override
  final BudgetsStep? step;

  BudgetListSummary get summary {
    final all = overview!.allSpending;
    final cap = all.cap;
    final remaining = all.remaining;
    final forecast = budgetRowForecast(
      forecasts?.allSpending,
      BudgetForecastCopy.budgets,
    );
    final marks = cap == null
        ? null
        : budgetTrackMarks(
            spend: all.spent,
            limit: cap,
            projected: forecasts?.allSpending?.projected,
          );
    final legendForecast = forecast != null;
    final legendLimit = marks?.limitLine != null;
    return (
      budgetID: all.capBudgetID,
      remaining: remaining == null
          ? 'No spending limit'
          : formatMoney(remaining),
      caption: cap == null
          ? ''
          : 'left of ${formatMoney(cap)} this month'
                '${all.capBudgetID == null ? ' (category limits)' : ''}',
      spent: formatMoney(all.spent),
      allowance: budgetAllowanceNote(all.allowance),
      marks: marks,
      overLimit: remaining != null && remaining < Decimal.zero,
      forecast: forecast,
      showsForecastLegend: legendForecast || legendLimit,
      legendForecast: legendForecast,
      legendLimit: legendLimit,
    );
  }

  BudgetsListViewState copyWith({BudgetsStep? Function()? step}) {
    return BudgetsListViewState(
      overview: overview,
      cards: cards,
      forecasts: forecasts,
      error: error,
      chartColours: chartColours,
      selectedBudgetID: selectedBudgetID,
      step: step == null ? this.step : step(),
    );
  }

  @override
  BudgetsListViewState withStep(BudgetsStep? Function() step) =>
      copyWith(step: step);
}

// MARK: - BudgetsListViewModel
abstract class BudgetsListViewModel {
  void requestBudgetDetail(String budgetID);
  void requestNewBudget();

  void retry();
  void clearStep();
}

// MARK: - BudgetsListNotifier
class BudgetsListNotifier extends AsyncNotifier<BudgetsListViewState>
    with
        LedgerBackedNotifier<BudgetsListViewState>,
        StepEmitting<BudgetsListViewState, BudgetsStep>
    implements BudgetsListViewModel {
  @override
  BudgetsListViewState build() {
    final currentLedger = ledger;
    final queries = analysisQueries;
    final month = ref.watch(budgetsMonthProvider);
    final today = ref.watch(todayProvider);
    final result = queries.readBudgets(month: month);
    final forecastResult = queries.readBudgetForecasts();
    final forecastValue = forecastResult.value;
    final forecastIsCurrent =
        forecastResult.sourceRevision == result.sourceRevision;
    final forecasts = forecastIsCurrent && forecastValue?.month == month
        ? forecastValue
        : null;
    final chartColours = ref.watch(
      displayPreferencesProvider.select((value) => value.chartColours),
    );
    final selection = ref.watch(selectedBudgetProvider);
    final showsForecastFailure = month == startOfMonthUtc(today);
    final error =
        result.failure ??
        (showsForecastFailure ? forecastResult.failure : null);
    return BudgetsListViewState(
      overview: result.value,
      forecasts: forecasts,
      cards: result.value == null
          ? const []
          : budgetListCards(
              result.value!.categoryBudgets,
              currentLedger.state,
              forecasts: forecasts,
              copy: BudgetForecastCopy.budgets,
            ),
      error: error,
      chartColours: chartColours,
      selectedBudgetID: selection,
      step: state.value?.step,
    );
  }

  @override
  void retry() => ref.read(analysisQueriesProvider)?.retry();

  @override
  void requestBudgetDetail(String budgetID) {
    ref.read(selectedBudgetProvider.notifier).select(budgetID);
  }

  @override
  void requestNewBudget() => emitStep(BudgetFormRequested());
}

// MARK: - Constants
final budgetsListViewModelProvider =
    AsyncNotifierProvider.autoDispose<
      BudgetsListNotifier,
      BudgetsListViewState
    >(BudgetsListNotifier.new, retry: (_, _) => null);
