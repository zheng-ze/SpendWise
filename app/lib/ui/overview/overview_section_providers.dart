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

AnalysisReads _reads(AnalysisReads? queries) {
  if (queries == null) {
    throw StateError('Overview sections require ready analysis queries.');
  }
  return queries;
}

/// Watches only the given reads and the ledger revision, so a change to any
/// other read neither reruns this section's mapping nor rebuilds its widget.
({AnalysisQueryResult<A> a, int revision, LedgerView ledger}) _watch<A>(
  Ref ref,
  _Read<A> a,
) {
  final session = requireLedgerSession(ref, _owner);
  final (result, revision) = ref.watch(
    analysisQueriesProvider.select(
      (queries) => (a(_reads(queries)), session.ledger.revision),
    ),
  );
  return (a: result, revision: revision, ledger: session.ledger.state);
}

({
  AnalysisQueryResult<A> a,
  AnalysisQueryResult<B> b,
  int revision,
  LedgerView ledger,
})
_watch2<A, B>(Ref ref, _Read<A> a, _Read<B> b) {
  final session = requireLedgerSession(ref, _owner);
  final (first, second, revision) = ref.watch(
    analysisQueriesProvider.select((queries) {
      final reads = _reads(queries);
      return (a(reads), b(reads), session.ledger.revision);
    }),
  );
  return (
    a: first,
    b: second,
    revision: revision,
    ledger: session.ledger.state,
  );
}

/// Sections derived from the ledger alone have no read, so they are always
/// ready and rebuild on a ledger revision change.
LedgerView _watchLedger(Ref ref) {
  final session = requireLedgerSession(ref, _owner);
  ref.watch(analysisQueriesProvider.select((_) => session.ledger.revision));
  return session.ledger.state;
}

// MARK: - Analysis sections

final overviewTodayProvider = Provider.autoDispose<SectionState<TodaySummary>>((
  ref,
) {
  final basis = _watch(ref, (reads) => reads.readToday());
  return sectionStateOf(basis.a, basis.revision, (value) => value);
});

final overviewRecentProvider =
    Provider.autoDispose<SectionState<List<OverviewEntryRow>>>((ref) {
      final day = ref.watch(todayProvider);
      final basis = _watch(ref, (reads) => reads.readRecent());
      return sectionStateOf(
        basis.a,
        basis.revision,
        (records) => overviewRecentRows(records, basis.ledger, day),
      );
    });

final overviewRecordedTodayProvider = Provider.autoDispose<bool>((ref) {
  final day = ref.watch(todayProvider);
  final basis = _watch(ref, (reads) => reads.readRecent());
  return overviewRecordedToday(basis.a.value, day);
});

final overviewUpcomingProvider =
    Provider.autoDispose<SectionState<List<OverviewUpcomingRow>>>((ref) {
      final basis = _watch(ref, (reads) => reads.readUpcoming());
      return sectionStateOf(
        basis.a,
        basis.revision,
        (items) => overviewUpcomingRows(items, basis.ledger),
      );
    });

final overviewThisMonthProvider =
    Provider.autoDispose<SectionState<OverviewThisMonth>>((ref) {
      final month = monthWindow(ref.watch(todayProvider));
      final basis = _watch2(
        ref,
        (reads) => reads.readPeriod(window: month),
        (reads) => reads.readRegisterDays(window: month),
      );
      return combine2(
        basis.a,
        basis.b,
        basis.revision,
        (summary, days) => overviewThisMonth(summary, days, month.start),
      );
    });

final overviewBudgetWatchProvider =
    Provider.autoDispose<SectionState<OverviewBudgetWatch>>((ref) {
      final month = monthWindow(ref.watch(todayProvider));
      final basis = _watch2(
        ref,
        (reads) => reads.readBudgets(month: month.start),
        (reads) => reads.readBudgetForecasts(),
      );
      return combine2(
        basis.a,
        basis.b,
        basis.revision,
        (overview, forecasts) =>
            overviewBudgetWatch(overview, forecasts, basis.ledger),
      );
    });

final overviewInsightsProvider =
    Provider.autoDispose<SectionState<OverviewInsights>>((ref) {
      final basis = _watch(ref, (reads) => reads.readMatchedDayInsights());
      return sectionStateOf(
        basis.a,
        basis.revision,
        (value) => overviewInsights(value, basis.ledger),
      );
    });

/// True when the insights read settled with nothing to show. It reads the
/// value even when stale so the tray does not flash back to a skeleton.
final overviewInsightsSettledEmptyProvider = Provider.autoDispose<bool>((ref) {
  final basis = _watch(ref, (reads) => reads.readMatchedDayInsights());
  final settled = basis.a.value;
  if (basis.a.state == AnalysisQueryState.failed || settled == null) {
    return false;
  }
  return settled.state == InsightState.available && settled.changes.isEmpty;
});

final overviewWeekSoFarProvider =
    Provider.autoDispose<SectionState<OverviewWeekSoFar>>((ref) {
      final basis = _watch(ref, (reads) => reads.readWeekSoFar());
      return sectionStateOf(basis.a, basis.revision, overviewWeekSoFar);
    });

final overviewPaceProvider =
    Provider.autoDispose<SectionState<OverviewPaceVsUsual>>((ref) {
      final basis = _watch(ref, (reads) => reads.readMonthPace());
      return sectionStateOf(basis.a, basis.revision, overviewPaceVsUsual);
    });

final overviewSubscriptionsProvider =
    Provider.autoDispose<SectionState<OverviewSubscriptions>>((ref) {
      final basis = _watch(ref, (reads) => reads.readSubscriptions());
      return sectionStateOf(
        basis.a,
        basis.revision,
        (value) => overviewSubscriptions(value, basis.ledger),
      );
    });

final overviewTopCategoriesProvider =
    Provider.autoDispose<SectionState<OverviewTopCategories>>((ref) {
      final month = monthWindow(ref.watch(todayProvider)).start;
      final basis = _watch(
        ref,
        (reads) => reads.readCategoryBreakdown(
          period: month,
          mode: AnalysisPeriodMode.month,
          kind: CategoryKind.expense,
          level: BreakdownLevel.categories,
        ),
      );
      return sectionStateOf(
        basis.a,
        basis.revision,
        (value) => overviewTopCategories(value, basis.ledger, month),
      );
    });

final overviewSpendingOverTimeProvider =
    Provider.autoDispose<SectionState<OverviewSpendingOverTime>>((ref) {
      final month = monthWindow(ref.watch(todayProvider)).start;
      final basis = _watch(
        ref,
        (reads) =>
            reads.readMonthSpread(endMonth: month, kind: CategoryKind.expense),
      );
      return sectionStateOf(basis.a, basis.revision, overviewSpendingOverTime);
    });

final overviewSafeToSpendProvider =
    Provider.autoDispose<SectionState<OverviewSafeToSpend>>((ref) {
      final basis = _watch(ref, (reads) => reads.readSafeToSpend());
      if (spendableAccountIDs(basis.ledger).isEmpty) {
        return const SectionReady(OverviewSafeToSpendNoAccount());
      }
      return sectionStateOf(basis.a, basis.revision, overviewSafeToSpend);
    });

// MARK: - Ledger-only sections

final overviewCardStatementsProvider =
    Provider.autoDispose<SectionState<List<OverviewCardStatementRow>>>((ref) {
      final basis = _watch(ref, (reads) => reads.readPayableCards());
      return sectionStateOf(basis.a, basis.revision, overviewCardStatements);
    });

final overviewAccountBalancesProvider =
    Provider.autoDispose<SectionState<List<OverviewBalanceRow>>>((ref) {
      final chosen = ref.watch(chosenAccountIDsProvider);
      final ledger = _watchLedger(ref);
      return SectionReady(overviewAccountBalanceRows(ledger, chosen));
    });

final overviewSavingsPocketProvider =
    Provider.autoDispose<SectionState<OverviewSavingsPocket?>>((ref) {
      final pocketID = ref.watch(savingsPocketIDProvider);
      final ledger = _watchLedger(ref);
      return SectionReady(overviewSavingsPocket(ledger, pocketID));
    });

final overviewAttentionProvider =
    Provider.autoDispose<SectionState<OverviewAttention?>>((ref) {
      final ledger = _watchLedger(ref);
      return SectionReady(overviewAttention(ledger.attentionItems(), ledger));
    });
