import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/boot/ledger_backed_notifier.dart';
import 'package:spendwise/boot/overview_preferences.dart';
import 'package:spendwise/boot/providers.dart';
import 'package:spendwise/ledger/analysis/analysis_query_result.dart';
import 'package:spendwise/ledger/analysis/analysis_reads.dart';
import 'package:spendwise/ledger/analysis/breakdowns/category_breakdown.dart';
import 'package:spendwise/ledger/analysis/breakdowns/scoped_trend.dart';
import 'package:spendwise/ledger/analysis/insights/insight_rules.dart';
import 'package:spendwise/ledger/analysis/queries/budget_forecasts_query.dart';
import 'package:spendwise/ledger/analysis/queries/budgets_query.dart';
import 'package:spendwise/ledger/analysis/queries/category_breakdown_query.dart';
import 'package:spendwise/ledger/analysis/queries/matched_day_insights_query.dart';
import 'package:spendwise/ledger/analysis/queries/month_pace_query.dart';
import 'package:spendwise/ledger/analysis/queries/month_spread_query.dart';
import 'package:spendwise/ledger/analysis/queries/payable_cards_query.dart';
import 'package:spendwise/ledger/analysis/queries/period_query.dart';
import 'package:spendwise/ledger/analysis/queries/recent_query.dart';
import 'package:spendwise/ledger/analysis/queries/register_days_query.dart';
import 'package:spendwise/ledger/analysis/queries/safe_to_spend_query.dart';
import 'package:spendwise/ledger/analysis/queries/subscriptions_query.dart';
import 'package:spendwise/ledger/analysis/queries/today_query.dart';
import 'package:spendwise/ledger/analysis/queries/upcoming_query.dart';
import 'package:spendwise/ledger/analysis/queries/week_so_far_query.dart';
import 'package:spendwise/ledger/analysis/summaries/today_summary.dart';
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

// MARK: - Reads

const _owner = 'Overview sections';

typedef _Read<R> = AnalysisQueryResult<R> Function(AnalysisReads reads);

/// Watches only the given read, so a change to any other read neither reruns
/// this section's mapping nor rebuilds its widget. A section that combines two
/// reads calls it twice.
AnalysisQueryResult<R> _watchRead<R>(Ref ref, _Read<R> read) {
  return ref.watch(
    analysisQueriesProvider.select(
      (queries) => read(requireReads(queries, _owner)),
    ),
  );
}

/// The ledger revision every read of a section is judged against.
int _watchRevision(Ref ref) {
  final session = requireLedgerSession(ref, _owner);
  return ref.watch(
    analysisQueriesProvider.select((_) => session.ledger.revision),
  );
}

LedgerView _ledgerOf(Ref ref) => requireLedgerSession(ref, _owner).ledger.state;

/// Sections derived from the ledger alone have no read, so they are always
/// ready and rebuild on a ledger revision change.
LedgerView _watchLedger(Ref ref) {
  _watchRevision(ref);
  return _ledgerOf(ref);
}

// MARK: - Analysis sections

final overviewTodayProvider = Provider.autoDispose<SectionState<TodaySummary>>((
  ref,
) {
  final today = _watchRead(ref, (reads) => reads.read(const TodayQuery()));
  return sectionStateOf(today, _watchRevision(ref), (value) => value);
});

final overviewRecentProvider =
    Provider.autoDispose<SectionState<List<OverviewEntryRow>>>((ref) {
      final day = ref.watch(todayProvider);
      final recent = _watchRead(ref, (reads) => reads.read(RecentQuery()));
      final ledger = _ledgerOf(ref);
      return sectionStateOf(
        recent,
        _watchRevision(ref),
        (records) => overviewRecentRows(records, ledger, day),
      );
    });

final overviewRecordedTodayProvider = Provider.autoDispose<bool>((ref) {
  final day = ref.watch(todayProvider);
  final recent = _watchRead(ref, (reads) => reads.read(RecentQuery()));
  return overviewRecordedToday(recent.value, day);
});

final overviewUpcomingProvider =
    Provider.autoDispose<SectionState<List<OverviewUpcomingRow>>>((ref) {
      final upcoming = _watchRead(ref, (reads) => reads.read(UpcomingQuery()));
      final ledger = _ledgerOf(ref);
      return sectionStateOf(
        upcoming,
        _watchRevision(ref),
        (items) => overviewUpcomingRows(items, ledger),
      );
    });

final overviewThisMonthProvider =
    Provider.autoDispose<SectionState<OverviewThisMonth>>((ref) {
      final month = monthWindow(ref.watch(todayProvider));
      final revision = _watchRevision(ref);
      final summary = _watchRead(
        ref,
        (reads) => reads.read(PeriodQuery(window: month)),
      );
      final days = _watchRead(
        ref,
        (reads) => reads.read(RegisterDaysQuery(window: month)),
      );
      final unready = unreadySectionOf<OverviewThisMonth>([
        summary,
        days,
      ], revision);
      if (unready != null) return unready;
      return SectionReady(
        overviewThisMonth(summary.value!, days.value!, month.start),
      );
    });

final overviewBudgetWatchProvider =
    Provider.autoDispose<SectionState<OverviewBudgetWatch>>((ref) {
      final month = monthWindow(ref.watch(todayProvider));
      final revision = _watchRevision(ref);
      final budgets = _watchRead(
        ref,
        (reads) => reads.read(BudgetsQuery(month: month.start)),
      );
      final forecasts = _watchRead(
        ref,
        (reads) => reads.read(const BudgetForecastsQuery()),
      );
      final ledger = _ledgerOf(ref);
      final unready = unreadySectionOf<OverviewBudgetWatch>([
        budgets,
        forecasts,
      ], revision);
      if (unready != null) return unready;
      return SectionReady(
        overviewBudgetWatch(budgets.value!, forecasts.value!, ledger),
      );
    });

final overviewInsightsProvider =
    Provider.autoDispose<SectionState<OverviewInsights>>((ref) {
      final insights = _watchRead(
        ref,
        (reads) => reads.read(const MatchedDayInsightsQuery()),
      );
      final ledger = _ledgerOf(ref);
      return sectionStateOf(
        insights,
        _watchRevision(ref),
        (value) => overviewInsights(value, ledger),
      );
    });

/// True when the insights read settled with nothing to show. It reads the
/// value even when stale so the tray does not flash back to a skeleton.
final overviewInsightsSettledEmptyProvider = Provider.autoDispose<bool>((ref) {
  final insights = _watchRead(
    ref,
    (reads) => reads.read(const MatchedDayInsightsQuery()),
  );
  final settled = insights.value;
  if (insights.state == AnalysisQueryState.failed || settled == null) {
    return false;
  }
  return settled.state == InsightState.available && settled.changes.isEmpty;
});

final overviewWeekSoFarProvider =
    Provider.autoDispose<SectionState<OverviewWeekSoFar>>((ref) {
      final week = _watchRead(
        ref,
        (reads) => reads.read(const WeekSoFarQuery()),
      );
      return sectionStateOf(week, _watchRevision(ref), overviewWeekSoFar);
    });

final overviewPaceProvider =
    Provider.autoDispose<SectionState<OverviewPaceVsUsual>>((ref) {
      final pace = _watchRead(
        ref,
        (reads) => reads.read(const MonthPaceQuery()),
      );
      return sectionStateOf(pace, _watchRevision(ref), overviewPaceVsUsual);
    });

final overviewSubscriptionsProvider =
    Provider.autoDispose<SectionState<OverviewSubscriptions>>((ref) {
      final subscriptions = _watchRead(
        ref,
        (reads) => reads.read(const SubscriptionsQuery()),
      );
      final ledger = _ledgerOf(ref);
      return sectionStateOf(
        subscriptions,
        _watchRevision(ref),
        (value) => overviewSubscriptions(value, ledger),
      );
    });

final overviewTopCategoriesProvider =
    Provider.autoDispose<SectionState<OverviewTopCategories>>((ref) {
      final month = monthWindow(ref.watch(todayProvider)).start;
      final breakdown = _watchRead(
        ref,
        (reads) => reads.read(
          CategoryBreakdownQuery(
            period: month,
            mode: AnalysisPeriodMode.month,
            kind: CategoryKind.expense,
            level: BreakdownLevel.categories,
          ),
        ),
      );
      final ledger = _ledgerOf(ref);
      return sectionStateOf(
        breakdown,
        _watchRevision(ref),
        (value) => overviewTopCategories(value, ledger, month),
      );
    });

final overviewSpendingOverTimeProvider =
    Provider.autoDispose<SectionState<OverviewSpendingOverTime>>((ref) {
      final month = monthWindow(ref.watch(todayProvider)).start;
      final spread = _watchRead(
        ref,
        (reads) => reads.read(
          MonthSpreadQuery(endMonth: month, kind: CategoryKind.expense),
        ),
      );
      return sectionStateOf(
        spread,
        _watchRevision(ref),
        overviewSpendingOverTime,
      );
    });

final overviewSafeToSpendProvider =
    Provider.autoDispose<SectionState<OverviewSafeToSpend>>((ref) {
      final safe = _watchRead(
        ref,
        (reads) => reads.read(const SafeToSpendQuery()),
      );
      final ledger = _ledgerOf(ref);
      return sectionStateOf<SafeToSpend, OverviewSafeToSpend>(
        safe,
        _watchRevision(ref),
        (value) => spendableAccountIDs(ledger).isEmpty
            ? const OverviewSafeToSpendNoAccount()
            : overviewSafeToSpend(value),
      );
    });

final overviewCardStatementsProvider =
    Provider.autoDispose<SectionState<List<OverviewCardStatementRow>>>((ref) {
      final cards = _watchRead(
        ref,
        (reads) => reads.read(const PayableCardsQuery()),
      );
      return sectionStateOf(cards, _watchRevision(ref), overviewCardStatements);
    });

// MARK: - Sections derived from the ledger alone

final overviewAccountBalancesProvider =
    Provider.autoDispose<List<OverviewBalanceRow>>((ref) {
      final chosen = ref.watch(chosenAccountIDsProvider);
      return overviewAccountBalanceRows(_watchLedger(ref), chosen);
    });

final overviewSavingsPocketProvider =
    Provider.autoDispose<OverviewSavingsPocket?>((ref) {
      final pocketID = ref.watch(savingsPocketIDProvider);
      return overviewSavingsPocket(_watchLedger(ref), pocketID);
    });

final overviewAttentionProvider = Provider.autoDispose<OverviewAttention?>((
  ref,
) {
  final ledger = _watchLedger(ref);
  return overviewAttention(ledger.attentionItems(), ledger);
});
