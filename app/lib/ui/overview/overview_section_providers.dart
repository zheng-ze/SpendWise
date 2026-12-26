import 'package:analysis/analysis_query_result.dart';
import 'package:analysis/analysis_reads.dart';
import 'package:analysis/breakdowns/category_breakdown.dart';
import 'package:analysis/breakdowns/scoped_trend.dart';
import 'package:analysis/insights/insight_rules.dart';
import 'package:analysis/queries/budget_forecasts_query.dart';
import 'package:analysis/queries/budgets_query.dart';
import 'package:analysis/queries/category_breakdown_query.dart';
import 'package:analysis/queries/matched_day_insights_query.dart';
import 'package:analysis/queries/month_pace_query.dart';
import 'package:analysis/queries/month_spread_query.dart';
import 'package:analysis/queries/payable_cards_query.dart';
import 'package:analysis/queries/period_query.dart';
import 'package:analysis/queries/recent_query.dart';
import 'package:analysis/queries/register_days_query.dart';
import 'package:analysis/queries/safe_to_spend_query.dart';
import 'package:analysis/queries/subscriptions_query.dart';
import 'package:analysis/queries/today_query.dart';
import 'package:analysis/queries/upcoming_query.dart';
import 'package:analysis/queries/week_so_far_query.dart';
import 'package:analysis/read_models/safe_to_spend.dart';
import 'package:analysis/summaries/today_summary.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:spendwise/boot/clock_providers.dart';
import 'package:spendwise/boot/ledger_backed_notifier.dart';
import 'package:spendwise/boot/overview_preferences.dart';
import 'package:spendwise/boot/providers.dart';
import 'package:spendwise/ui/common/base/section_state.dart';
import 'package:spendwise/ui/overview/overview_account_balances_mapping.dart';
import 'package:spendwise/ui/overview/overview_attention_mapping.dart';
import 'package:spendwise/ui/overview/overview_budget_watch_mapping.dart';
import 'package:spendwise/ui/overview/overview_card_statement_mapping.dart';
import 'package:spendwise/ui/overview/overview_coming_up_mapping.dart';
import 'package:spendwise/ui/overview/overview_insights_mapping.dart';
import 'package:spendwise/ui/overview/overview_pace_mapping.dart';
import 'package:spendwise/ui/overview/overview_recent_mapping.dart';
import 'package:spendwise/ui/overview/overview_row_types.dart';
import 'package:spendwise/ui/overview/overview_safe_to_spend_mapping.dart';
import 'package:spendwise/ui/overview/overview_savings_pocket_mapping.dart';
import 'package:spendwise/ui/overview/overview_spending_over_time_mapping.dart';
import 'package:spendwise/ui/overview/overview_subscriptions_mapping.dart';
import 'package:spendwise/ui/overview/overview_this_month_mapping.dart';
import 'package:spendwise/ui/overview/overview_top_categories_mapping.dart';

const _owner = 'Overview sections';

typedef _Read<R> = AnalysisQueryResult<R> Function(AnalysisReads reads);

ProviderListenable<AnalysisQueryResult<R>> _readOf<R>(_Read<R> read) {
  return analysisQueriesProvider.select(
    (queries) => read(requireReads(queries, _owner)),
  );
}

final Provider<int> _revisionProvider = Provider.autoDispose<int>((ref) {
  final session = requireLedgerSession(
    ref.watch(ledgerSessionProvider),
    _owner,
  );
  return ref.watch(
    analysisQueriesProvider.select((_) => session.ledger.revision),
  );
});

final Provider<SectionState<TodaySummary>>
overviewTodayProvider = Provider.autoDispose<SectionState<TodaySummary>>((ref) {
  final today = ref.watch(_readOf((reads) => reads.read(const TodayQuery())));
  return sectionStateOf(today, ref.watch(_revisionProvider), (value) => value);
});

final Provider<SectionState<List<OverviewEntryRow>>> overviewRecentProvider =
    Provider.autoDispose<SectionState<List<OverviewEntryRow>>>((ref) {
      final day = ref.watch(todayProvider);
      final recent = ref.watch(_readOf((reads) => reads.read(RecentQuery())));
      final ledger = requireLedgerView(
        ref.watch(ledgerSessionProvider),
        _owner,
      );
      return sectionStateOf(
        recent,
        ref.watch(_revisionProvider),
        (records) => overviewRecentRows(records, ledger, day),
      );
    });

final Provider<bool> overviewRecordedTodayProvider = Provider.autoDispose<bool>(
  (ref) {
    final day = ref.watch(todayProvider);
    final recent = ref.watch(_readOf((reads) => reads.read(RecentQuery())));
    return overviewRecordedToday(recent.value, day);
  },
);

final Provider<SectionState<List<OverviewUpcomingRow>>>
overviewUpcomingProvider =
    Provider.autoDispose<SectionState<List<OverviewUpcomingRow>>>((ref) {
      final upcoming = ref.watch(
        _readOf((reads) => reads.read(UpcomingQuery())),
      );
      final ledger = requireLedgerView(
        ref.watch(ledgerSessionProvider),
        _owner,
      );
      return sectionStateOf(
        upcoming,
        ref.watch(_revisionProvider),
        (items) => overviewUpcomingRows(items, ledger),
      );
    });

final Provider<SectionState<OverviewThisMonth>> overviewThisMonthProvider =
    Provider.autoDispose<SectionState<OverviewThisMonth>>((ref) {
      final month = monthWindow(ref.watch(todayProvider));
      final revision = ref.watch(_revisionProvider);
      final summary = ref.watch(
        _readOf((reads) => reads.read(PeriodQuery(window: month))),
      );
      final days = ref.watch(
        _readOf((reads) => reads.read(RegisterDaysQuery(window: month))),
      );
      final unready = unreadySectionOf<OverviewThisMonth>([
        summary,
        days,
      ], revision);
      if (unready != null) return unready;
      final summaryValue = summary.value;
      final daysValue = days.value;
      if (summaryValue == null || daysValue == null) {
        return const SectionFailed<OverviewThisMonth>();
      }
      return SectionReady(
        overviewThisMonth(summaryValue, daysValue, month.start),
      );
    });

final Provider<SectionState<OverviewBudgetWatch>> overviewBudgetWatchProvider =
    Provider.autoDispose<SectionState<OverviewBudgetWatch>>((ref) {
      final month = monthWindow(ref.watch(todayProvider));
      final revision = ref.watch(_revisionProvider);
      final budgets = ref.watch(
        _readOf((reads) => reads.read(BudgetsQuery(month: month.start))),
      );
      final forecasts = ref.watch(
        _readOf((reads) => reads.read(const BudgetForecastsQuery())),
      );
      final ledger = requireLedgerView(
        ref.watch(ledgerSessionProvider),
        _owner,
      );
      final unready = unreadySectionOf<OverviewBudgetWatch>([
        budgets,
        forecasts,
      ], revision);
      if (unready != null) return unready;
      final budgetsValue = budgets.value;
      final forecastsValue = forecasts.value;
      if (budgetsValue == null || forecastsValue == null) {
        return const SectionFailed<OverviewBudgetWatch>();
      }
      return SectionReady(
        overviewBudgetWatch(budgetsValue, forecastsValue, ledger),
      );
    });

final Provider<SectionState<OverviewInsights>> overviewInsightsProvider =
    Provider.autoDispose<SectionState<OverviewInsights>>((ref) {
      final insights = ref.watch(
        _readOf((reads) => reads.read(const MatchedDayInsightsQuery())),
      );
      final ledger = requireLedgerView(
        ref.watch(ledgerSessionProvider),
        _owner,
      );
      return sectionStateOf(
        insights,
        ref.watch(_revisionProvider),
        (value) => overviewInsights(value, ledger),
      );
    });

final Provider<bool> overviewInsightsSettledEmptyProvider =
    Provider.autoDispose<bool>((ref) {
      final insights = ref.watch(
        _readOf((reads) => reads.read(const MatchedDayInsightsQuery())),
      );
      final settled = insights.value;
      if (insights.state == AnalysisQueryState.failed || settled == null) {
        return false;
      }
      return settled.state == InsightState.available && settled.changes.isEmpty;
    });

final Provider<SectionState<OverviewWeekSoFar>> overviewWeekSoFarProvider =
    Provider.autoDispose<SectionState<OverviewWeekSoFar>>((ref) {
      final week = ref.watch(
        _readOf((reads) => reads.read(const WeekSoFarQuery())),
      );
      return sectionStateOf(
        week,
        ref.watch(_revisionProvider),
        overviewWeekSoFar,
      );
    });

final Provider<SectionState<OverviewPaceVsUsual>> overviewPaceProvider =
    Provider.autoDispose<SectionState<OverviewPaceVsUsual>>((ref) {
      final pace = ref.watch(
        _readOf((reads) => reads.read(const MonthPaceQuery())),
      );
      return sectionStateOf(
        pace,
        ref.watch(_revisionProvider),
        overviewPaceVsUsual,
      );
    });

final Provider<SectionState<OverviewSubscriptions>>
overviewSubscriptionsProvider =
    Provider.autoDispose<SectionState<OverviewSubscriptions>>((ref) {
      final subscriptions = ref.watch(
        _readOf((reads) => reads.read(const SubscriptionsQuery())),
      );
      final ledger = requireLedgerView(
        ref.watch(ledgerSessionProvider),
        _owner,
      );
      return sectionStateOf(
        subscriptions,
        ref.watch(_revisionProvider),
        (value) => overviewSubscriptions(value, ledger),
      );
    });

final Provider<SectionState<OverviewTopCategories>>
overviewTopCategoriesProvider =
    Provider.autoDispose<SectionState<OverviewTopCategories>>((ref) {
      final month = monthWindow(ref.watch(todayProvider)).start;
      final breakdown = ref.watch(
        _readOf(
          (reads) => reads.read(
            CategoryBreakdownQuery(
              period: month,
              mode: AnalysisPeriodMode.month,
              kind: CategoryKind.expense,
              level: BreakdownLevel.categories,
            ),
          ),
        ),
      );
      final ledger = requireLedgerView(
        ref.watch(ledgerSessionProvider),
        _owner,
      );
      return sectionStateOf(
        breakdown,
        ref.watch(_revisionProvider),
        (value) => overviewTopCategories(value, ledger, month),
      );
    });

final Provider<SectionState<OverviewSpendingOverTime>>
overviewSpendingOverTimeProvider =
    Provider.autoDispose<SectionState<OverviewSpendingOverTime>>((ref) {
      final month = monthWindow(ref.watch(todayProvider)).start;
      final spread = ref.watch(
        _readOf(
          (reads) => reads.read(
            MonthSpreadQuery(endMonth: month, kind: CategoryKind.expense),
          ),
        ),
      );
      return sectionStateOf(
        spread,
        ref.watch(_revisionProvider),
        overviewSpendingOverTime,
      );
    });

final Provider<SectionState<OverviewSafeToSpend>> overviewSafeToSpendProvider =
    Provider.autoDispose<SectionState<OverviewSafeToSpend>>((ref) {
      final safe = ref.watch(
        _readOf((reads) => reads.read(const SafeToSpendQuery())),
      );
      final ledger = requireLedgerView(
        ref.watch(ledgerSessionProvider),
        _owner,
      );
      return sectionStateOf<SafeToSpend, OverviewSafeToSpend>(
        safe,
        ref.watch(_revisionProvider),
        (value) => spendableAccountIDs(ledger).isEmpty
            ? const OverviewSafeToSpendNoAccount()
            : overviewSafeToSpend(value),
      );
    });

final Provider<SectionState<List<OverviewCardStatementRow>>>
overviewCardStatementsProvider =
    Provider.autoDispose<SectionState<List<OverviewCardStatementRow>>>((ref) {
      final cards = ref.watch(
        _readOf((reads) => reads.read(const PayableCardsQuery())),
      );
      return sectionStateOf(
        cards,
        ref.watch(_revisionProvider),
        overviewCardStatements,
      );
    });

final Provider<List<OverviewBalanceRow>> overviewAccountBalancesProvider =
    Provider.autoDispose<List<OverviewBalanceRow>>((ref) {
      final chosen = ref.watch(chosenAccountIDsProvider);
      ref.watch(_revisionProvider);
      return overviewAccountBalanceRows(
        requireLedgerView(ref.watch(ledgerSessionProvider), _owner),
        chosen,
      );
    });

final Provider<OverviewSavingsPocket?> overviewSavingsPocketProvider =
    Provider.autoDispose<OverviewSavingsPocket?>((ref) {
      final pocketID = ref.watch(savingsPocketIDProvider);
      ref.watch(_revisionProvider);
      return overviewSavingsPocket(
        requireLedgerView(ref.watch(ledgerSessionProvider), _owner),
        pocketID,
      );
    });

final Provider<OverviewAttention?> overviewAttentionProvider =
    Provider.autoDispose<OverviewAttention?>((ref) {
      ref.watch(_revisionProvider);
      final ledger = requireLedgerView(
        ref.watch(ledgerSessionProvider),
        _owner,
      );
      return overviewAttention(ledger.attentionItems(), ledger);
    });
