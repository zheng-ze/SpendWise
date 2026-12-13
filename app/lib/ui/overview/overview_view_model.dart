import 'dart:async';

import 'package:domain/domain.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/boot/ledger_backed_notifier.dart';
import 'package:spendwise/boot/overview_preferences.dart';
import 'package:spendwise/boot/providers.dart';
import 'package:spendwise/ledger/analysis/analysis_query_result.dart';
import 'package:spendwise/ledger/analysis/breakdowns/category_breakdown.dart';
import 'package:spendwise/ledger/analysis/breakdowns/scoped_trend.dart';
import 'package:spendwise/ledger/analysis/budgets/budget_forecast.dart';
import 'package:spendwise/ledger/analysis/budgets/budget_overview.dart';
import 'package:spendwise/ledger/analysis/insights/insight_rules.dart';
import 'package:spendwise/ledger/analysis/insights/matched_day_insights.dart';
import 'package:spendwise/ledger/analysis/summaries/period_summary.dart';
import 'package:spendwise/ledger/analysis/summaries/today_summary.dart';
import 'package:spendwise/ledger/analysis/summaries/upcoming.dart';
import 'package:spendwise/ui/budgets/budget_list/budget_list_cards.dart';
import 'package:spendwise/ui/common/base/section_state.dart';
import 'package:spendwise/ui/common/base/step_emitting.dart';
import 'package:spendwise/ui/format/date_format.dart';
import 'package:spendwise/ui/format/money_format.dart';
import 'package:spendwise/ui/overview/overview_account_balances_mapping.dart';
import 'package:spendwise/ui/overview/overview_attention_mapping.dart';
import 'package:spendwise/ui/overview/overview_budget_watch_headline.dart';
import 'package:spendwise/ui/overview/overview_card_statement_mapping.dart';
import 'package:spendwise/ui/overview/overview_insights_mapping.dart';
import 'package:spendwise/ui/overview/overview_notices.dart';
import 'package:spendwise/ui/overview/overview_notices_view_model.dart';
import 'package:spendwise/ui/overview/overview_pace_mapping.dart';
import 'package:spendwise/ui/overview/overview_safe_to_spend_mapping.dart';
import 'package:spendwise/ui/overview/overview_savings_pocket_mapping.dart';
import 'package:spendwise/ui/overview/overview_spending_over_time_mapping.dart';
import 'package:spendwise/ui/overview/overview_subscriptions_mapping.dart';
import 'package:spendwise/ui/overview/overview_top_categories_mapping.dart';
import 'package:spendwise/ui/transactions/daily_list/transaction_row.dart';

// MARK: - Constants
const _todayLabel = 'Today';
const _captionSeparator = ' / ';
const _planCaption = 'Plan';
const _datedAheadCaption = 'Dated ahead';
const _statementTitleSuffix = 'statement closes';
const _statementCaptionPrefix = 'This cycle so far: ';
const _unnamedCardTitle = 'Card';
const _budgetWatchRowLimit = 3;

// MARK: - OverviewEntryRow
class OverviewEntryRow {
  const OverviewEntryRow({
    required this.entryId,
    required this.title,
    required this.caption,
    required this.symbolName,
    required this.color,
    required this.amount,
    required this.amountKind,
  });

  final String entryId;
  final String title;
  final String caption;
  final String symbolName;
  final Color color;
  final Decimal amount;
  final AmountKind amountKind;
}

// MARK: - OverviewUpcomingRow
class OverviewUpcomingRow {
  const OverviewUpcomingRow({
    required this.day,
    required this.month,
    required this.title,
    required this.caption,
    this.amount,
    this.amountKind,
  });

  final String day;
  final String month;
  final String title;
  final String caption;
  final Decimal? amount;
  final AmountKind? amountKind;
}

// MARK: - OverviewThisMonth
class OverviewMonthFigures {
  const OverviewMonthFigures({
    required this.spent,
    required this.income,
    required this.net,
    required this.netKind,
  });

  final String spent;
  final String income;
  final String net;
  final AmountKind netKind;
}

class OverviewThisMonth {
  const OverviewThisMonth({required this.caption, required this.figures});

  final String caption;
  final OverviewMonthFigures? figures;
}

// MARK: - OverviewBudgetWatch
class OverviewBudgetWatch {
  const OverviewBudgetWatch({required this.cards, required this.headline});

  final List<BudgetListCard> cards;
  final String? headline;
}

// MARK: - OverviewViewState
class OverviewViewState implements HasStep<OverviewViewState, OverviewStep> {
  const OverviewViewState({
    required this.day,
    required this.today,
    required this.recent,
    required this.upcoming,
    required this.thisMonth,
    required this.accountBalances,
    this.budgetWatch = const SectionLoading(),
    this.insights = const SectionLoading(),
    this.weekSoFar = const SectionLoading(),
    this.paceVsUsual = const SectionLoading(),
    this.cardStatements,
    this.topCategories = const SectionLoading(),
    this.spendingOverTime = const SectionLoading(),
    this.savingsPocket,
    this.safeToSpend,
    this.subscriptions,
    this.attention,
    this.insightsSettledEmpty = false,
    this.recordedToday = false,
    this.step,
  });

  final DateTime day;
  final SectionState<TodaySummary> today;
  final List<OverviewEntryRow>? recent;
  final List<OverviewUpcomingRow>? upcoming;
  final SectionState<OverviewThisMonth> thisMonth;
  final List<OverviewBalanceRow> accountBalances;
  final SectionState<OverviewBudgetWatch> budgetWatch;
  final SectionState<OverviewInsights> insights;
  final SectionState<OverviewWeekSoFar> weekSoFar;
  final SectionState<OverviewPaceVsUsual> paceVsUsual;
  final List<OverviewCardStatementRow>? cardStatements;
  final SectionState<OverviewTopCategories> topCategories;
  final SectionState<OverviewSpendingOverTime> spendingOverTime;
  final OverviewSavingsPocket? savingsPocket;
  final OverviewSafeToSpend? safeToSpend;
  final OverviewSubscriptions? subscriptions;
  final OverviewAttention? attention;

  final bool insightsSettledEmpty;
  final bool recordedToday;
  @override
  final OverviewStep? step;

  @override
  OverviewViewState withStep(OverviewStep? Function() step) =>
      OverviewViewState(
        day: day,
        today: today,
        recent: recent,
        upcoming: upcoming,
        thisMonth: thisMonth,
        accountBalances: accountBalances,
        budgetWatch: budgetWatch,
        insights: insights,
        weekSoFar: weekSoFar,
        paceVsUsual: paceVsUsual,
        cardStatements: cardStatements,
        topCategories: topCategories,
        spendingOverTime: spendingOverTime,
        savingsPocket: savingsPocket,
        safeToSpend: safeToSpend,
        subscriptions: subscriptions,
        attention: attention,
        insightsSettledEmpty: insightsSettledEmpty,
        recordedToday: recordedToday,
        step: step(),
      );
}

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

// MARK: - OverviewViewModel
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
  void clearStep();
}

// MARK: - OverviewNotifier
class OverviewNotifier extends AsyncNotifier<OverviewViewState>
    with
        LedgerBackedNotifier<OverviewViewState>,
        StepEmitting<OverviewViewState, OverviewStep>
    implements OverviewViewModel {
  @override
  OverviewViewState build() {
    final day = ref.watch(todayProvider);
    final chosenIDs = ref.watch(chosenAccountIDsProvider);
    final pocketID = ref.watch(savingsPocketIDProvider);
    final currentLedger = ledger;
    final queries = analysisQueries;
    final ledgerState = currentLedger.state;
    final revision = currentLedger.revision;
    final month = monthWindow(day);
    final recent = queries.readRecent().value;
    final upcoming = queries.readUpcoming().value;
    final monthEntries = queries.readRegisterDays(window: month).value;
    final today = sectionStateOf(
      queries.readToday(),
      revision,
      (value) => value,
    );
    final thisMonth = sectionStateOf(
      queries.readPeriod(window: month),
      revision,
      (summary) =>
          _thisMonth(summary, monthEntries?.isNotEmpty ?? true, month.start),
    );
    final budgetWatch = _budgetWatchSection(
      queries.readBudgets(month: month.start),
      queries.readBudgetForecasts(),
      revision,
      ledgerState,
    );
    final insightsRead = queries.readMatchedDayInsights();
    final insights = sectionStateOf(
      insightsRead,
      revision,
      (value) => overviewInsights(value, ledgerState),
    );
    final weekSoFar = sectionStateOf(
      queries.readWeekSoFar(),
      revision,
      overviewWeekSoFar,
    );
    final pace = sectionStateOf(
      queries.readMonthPace(),
      revision,
      overviewPaceVsUsual,
    );
    final subscriptions = sectionStateOf(
      queries.readSubscriptions(),
      revision,
      (value) => overviewSubscriptions(value, ledgerState),
    );
    final topCategories = sectionStateOf(
      queries.readCategoryBreakdown(
        period: month.start,
        mode: AnalysisPeriodMode.month,
        kind: CategoryKind.expense,
        level: BreakdownLevel.categories,
      ),
      revision,
      (value) => overviewTopCategories(value, ledgerState, month.start),
    );
    final spendingOverTime = sectionStateOf(
      queries.readMonthSpread(
        endMonth: month.start,
        kind: CategoryKind.expense,
      ),
      revision,
      overviewSpendingOverTime,
    );
    final payableCards = queries.readPayableCards().value;
    final safeToSpend = _safeToSpendState(
      queries.readSafeToSpend().value,
      ledgerState,
    );
    final newest = recent?.firstOrNull;
    return OverviewViewState(
      day: day,
      today: today,
      thisMonth: thisMonth,
      accountBalances: overviewAccountBalanceRows(ledgerState, chosenIDs),
      savingsPocket: overviewSavingsPocket(ledgerState, pocketID),
      safeToSpend: safeToSpend,
      attention: overviewAttention(ledgerState.attentionItems(), ledgerState),
      budgetWatch: budgetWatch,
      insights: insights,
      insightsSettledEmpty: _isSettledEmpty(
        insightsRead.value,
        insights is SectionFailed,
      ),
      weekSoFar: weekSoFar,
      paceVsUsual: pace,
      topCategories: topCategories,
      spendingOverTime: spendingOverTime,
      subscriptions: subscriptions.valueOrNull,
      cardStatements: payableCards == null
          ? null
          : overviewCardStatements(payableCards),
      recordedToday: newest?.entry.date == day,
      recent: recent == null
          ? null
          : [
              for (final record in recent)
                _entryRow(record.entry, ledgerState, day),
            ],
      upcoming: upcoming == null
          ? null
          : [for (final item in upcoming) _upcomingRow(item, ledgerState)],
      step: state.value?.step,
    );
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

// MARK: - Row Mapping
OverviewEntryRow _entryRow(Entry entry, LedgerView ledger, DateTime today) {
  final row = transactionRow(entry, ledger);
  final isToday = entry.date == today;
  final date = isToday ? _todayLabel : formatDayMonthShort(entry.date);
  return OverviewEntryRow(
    entryId: entry.id,
    title: row.note.isEmpty ? row.title : row.note,
    caption: [date, row.title, row.accountLine].join(_captionSeparator),
    symbolName: row.symbolName,
    color: row.color,
    amount: row.amount,
    amountKind: row.amountKind,
  );
}

SectionState<OverviewBudgetWatch> _budgetWatchSection(
  AnalysisQueryResult<BudgetsOverview> budgets,
  AnalysisQueryResult<BudgetForecasts> forecastRead,
  int revision,
  LedgerView ledgerState,
) {
  final anyFailed =
      budgets.state == AnalysisQueryState.failed ||
      forecastRead.state == AnalysisQueryState.failed;
  if (anyFailed) return const SectionFailed();
  final overview = budgets.valueIfCurrentAt(revision);
  final forecasts = forecastRead.valueIfCurrentAt(revision);
  if (overview == null || forecasts == null) return const SectionLoading();
  final cards = budgetListCards(
    overview.categoryBudgets.take(_budgetWatchRowLimit),
    ledgerState,
    forecasts: forecasts,
    copy: BudgetForecastCopy.budgetWatch,
  );
  return SectionReady(
    OverviewBudgetWatch(cards: cards, headline: budgetWatchHeadline(forecasts)),
  );
}

OverviewSafeToSpend? _safeToSpendState(
  SafeToSpend? value,
  LedgerView ledgerState,
) {
  if (spendableAccountIDs(ledgerState).isEmpty) {
    return const OverviewSafeToSpendNoAccount();
  }
  return value == null ? null : overviewSafeToSpend(value);
}

bool _isSettledEmpty(MatchedDayInsights? settled, bool failed) =>
    !failed &&
    settled != null &&
    settled.state == InsightState.available &&
    settled.changes.isEmpty;

AmountKind _netKind(Decimal net) {
  if (net > Decimal.zero) return AmountKind.income;
  if (net < Decimal.zero) return AmountKind.expense;
  return AmountKind.transfer;
}

OverviewThisMonth _thisMonth(
  PeriodSummary summary,
  bool hasEntries,
  DateTime monthStart,
) {
  final figures = OverviewMonthFigures(
    spent: formatSignedMoney(-summary.spent, symbol: false),
    income: formatSignedMoney(summary.income, symbol: false),
    net: formatSignedMoney(summary.net, symbol: false),
    netKind: _netKind(summary.net),
  );
  return OverviewThisMonth(
    caption: formatMonthName(monthStart),
    figures: hasEntries ? figures : null,
  );
}

OverviewUpcomingRow _upcomingRow(UpcomingItem item, LedgerView ledger) {
  final day = '${item.date.day}';
  final month = formatMonthShort(item.date);
  return switch (item) {
    UpcomingStatement() => OverviewUpcomingRow(
      day: day,
      month: month,
      title: '${item.accountName ?? _unnamedCardTitle} $_statementTitleSuffix',
      caption: '$_statementCaptionPrefix${formatMoney(item.cycleAmount)}',
    ),
    UpcomingPlan(:final occurrence) => _datedRow(
      occurrence.projected.entry,
      ledger,
      day,
      month,
      _planCaption,
    ),
    UpcomingEntry(:final record) => _datedRow(
      record.entry,
      ledger,
      day,
      month,
      _datedAheadCaption,
    ),
  };
}

OverviewUpcomingRow _datedRow(
  Entry entry,
  LedgerView ledger,
  String day,
  String month,
  String origin,
) {
  final row = transactionRow(entry, ledger);
  return OverviewUpcomingRow(
    day: day,
    month: month,
    title: row.note.isEmpty ? row.title : row.note,
    caption: '$origin$_captionSeparator${row.accountLine}',
    amount: row.amount,
    amountKind: row.amountKind,
  );
}

// MARK: - Constants
final overviewViewModelProvider =
    AsyncNotifierProvider.autoDispose<OverviewNotifier, OverviewViewState>(
      OverviewNotifier.new,
      retry: (_, _) => null,
    );
