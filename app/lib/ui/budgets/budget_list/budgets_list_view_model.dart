import 'package:analysis/budgets/budget_forecast.dart';
import 'package:analysis/budgets/budget_overview.dart';
import 'package:analysis/queries/budget_forecasts_query.dart';
import 'package:analysis/queries/budgets_query.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/boot/analysis_providers.dart';
import 'package:spendwise/boot/clock_providers.dart';
import 'package:spendwise/boot/display_preferences_providers.dart';
import 'package:spendwise/boot/ledger_backed_notifier.dart';
import 'package:spendwise/boot/ledger_providers.dart';
import 'package:spendwise/settings/display_preferences.dart';
import 'package:spendwise/ui/budgets/budget_detail/budget_detail_view_model.dart';
import 'package:spendwise/ui/budgets/budget_list/budget_list_cards.dart';
import 'package:spendwise/ui/budgets/budget_list/budget_selection.dart';
import 'package:spendwise/ui/budgets/budget_list/budgets_month.dart';
import 'package:spendwise/ui/common/base/step_channel.dart';
import 'package:spendwise/ui/format/money_format.dart';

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

class BudgetsListViewState {
  const new({
    this.overview,
    this.cards = const [],
    this.forecasts,
    this.error,
    this.chartColours = ChartColours.categoryColours,
    this.selectedBudgetID,
  });

  final BudgetsOverview? overview;
  final List<BudgetListCard> cards;
  final BudgetForecasts? forecasts;
  final Object? error;
  final ChartColours chartColours;
  final String? selectedBudgetID;

  BudgetListSummary? get summary {
    final current = overview;
    if (current == null) return null;
    final all = current.allSpending;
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
}

abstract class BudgetsListViewModel {
  void requestBudgetDetail(String budgetID);
  void requestNewBudget();

  void retry();
}

class BudgetsListNotifier extends AsyncNotifier<BudgetsListViewState>
    with LedgerBackedNotifier<BudgetsListViewState>, StepEmitter<BudgetsStep>
    implements BudgetsListViewModel {
  @override
  BudgetsListViewState build() {
    ref
      ..watch(ledgerReadsProvider)
      ..watch(analysisQueriesProvider);
    final currentLedger = ledger;
    final queries = analysisQueries;
    final month = ref.watch(budgetsMonthProvider);
    final today = ref.watch(todayProvider);
    final result = queries.read(BudgetsQuery(month: month));
    final forecastResult = queries.read(const BudgetForecastsQuery());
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
    final overview = result.value;
    return BudgetsListViewState(
      overview: overview,
      forecasts: forecasts,
      cards: overview == null
          ? const []
          : budgetListCards(
              overview.categoryBudgets,
              currentLedger.state,
              forecasts: forecasts,
              copy: BudgetForecastCopy.budgets,
            ),
      error: error,
      chartColours: chartColours,
      selectedBudgetID: selection,
    );
  }

  @override
  void retry() => ref.read(analysisQueriesProvider)?.retry();

  @override
  void requestBudgetDetail(String budgetID) {
    ref.read(selectedBudgetProvider.notifier).value = budgetID;
  }

  @override
  void requestNewBudget() => emitStep(BudgetFormRequested());
}

final AsyncNotifierProvider<BudgetsListNotifier, BudgetsListViewState>
budgetsListViewModelProvider =
    AsyncNotifierProvider.autoDispose<
      BudgetsListNotifier,
      BudgetsListViewState
    >(BudgetsListNotifier.new, retry: (_, _) => null);
