import 'package:domain/domain.dart';
import 'package:spendwise/ledger/analysis/analysis_query_result.dart';
import 'package:spendwise/ledger/analysis/insights/completeness.dart';
import 'package:spendwise/ledger/analysis/summaries/payable_cards.dart';
import 'package:spendwise/ledger/analysis/summaries/upcoming.dart';
import 'package:spendwise/ledger/analysis_queries_base.dart';
import 'package:spendwise/ledger/query_memo.dart';

// MARK: - Register

mixin AnalysisLedgerReads on AnalysisQueriesBase {
  AnalysisQueryResult<List<UpcomingItem>> readUpcoming({
    DateRange? window,
    Set<String>? sourceIDs,
  }) {
    final resolved =
        window ?? DateRange(today, today.add(const Duration(days: 42)));
    final start = startOfDayUtc(resolved.start);
    final end = startOfDayUtc(resolved.end);
    final identity =
        'upcoming|${start.toIso8601String()}|${end.toIso8601String()}|'
        '${scopeIdentity(sourceIDs)}';
    return readLedgerOnly<List<UpcomingItem>>(
      identity,
      '$identity|${today.toIso8601String()}|${ledger.revision}',
      () => upcomingItems(
        ledger: ledger.state,
        today: today,
        window: resolved,
        sourceIDs: sourceIDs,
      ),
    );
  }

  // MARK: - Search

  // MARK: - Calendar

  // MARK: - Statements

  AnalysisQueryResult<CardStatement?> readCardStatement({
    required String accountID,
  }) {
    final id = normalizedID(accountID);
    final identity = 'card|$id';
    return readLedgerOnly<CardStatement?>(
      identity,
      '$identity|${today.toIso8601String()}|${ledger.revision}',
      () => cardStatement(ledger: ledger.state, accountID: id, today: today),
    );
  }

  AnalysisQueryResult<List<PayableCard>> readPayableCards() {
    const identity = 'payable-cards';
    return readLedgerOnly<List<PayableCard>>(
      identity,
      '$identity|${today.toIso8601String()}|${ledger.revision}',
      () => payableCards(ledger: ledger.state, today: today),
    );
  }

  AnalysisQueryResult<SafeToSpend> readSafeToSpend() {
    const identity = 'safe-to-spend';
    return readLedgerOnly<SafeToSpend>(
      identity,
      '$identity|${today.toIso8601String()}|${ledger.revision}',
      () => safeToSpend(ledger: ledger.state, today: today),
    );
  }

  AnalysisQueryResult<PlansCashFlow> readPlansCashFlow() {
    const identity = 'plans-cash-flow';
    return readLedgerOnly<PlansCashFlow>(
      identity,
      '$identity|${today.toIso8601String()}|${ledger.revision}',
      () => plansCashFlow(ledger: ledger.state, today: today),
    );
  }

  AnalysisQueryResult<NetWorthSeries> readNetWorthSeries() {
    const identity = 'net-worth-series';
    return readLedgerOnly<NetWorthSeries>(
      identity,
      '$identity|${today.toIso8601String()}|${ledger.revision}',
      () => netWorthSeries(ledger: ledger.state, today: today),
    );
  }

  AnalysisQueryResult<Subscriptions> readSubscriptions() {
    const identity = 'subscriptions';
    return readLedgerOnly<Subscriptions>(
      identity,
      '$identity|${today.toIso8601String()}|${ledger.revision}',
      () => subscriptions(ledger: ledger.state, today: today),
    );
  }

  AnalysisQueryResult<DateTime?> readFirstRecordMonth() {
    const identity = 'first-record-month';
    return readLedgerOnly<DateTime?>(
      identity,
      '$identity|${ledger.revision}',
      () => firstRecordMonth(ledger.state),
    );
  }

  // MARK: - Completeness

  AnalysisQueryResult<PeriodCompletenessResult> readMonthCompleteness({
    required DateTime month,
  }) {
    final window = monthWindow(month);
    final identity = 'month-completeness|${window.start.toIso8601String()}';
    return readLedgerOnly<PeriodCompletenessResult>(
      identity,
      '$identity|${today.toIso8601String()}|${ledger.revision}',
      () => completeness(window),
    );
  }

  AnalysisQueryResult<PeriodCompletenessResult> readWeekCompleteness({
    required DateTime containingDay,
  }) {
    final window = weekWindow(containingDay);
    final identity = 'week-completeness|${window.start.toIso8601String()}';
    return readLedgerOnly<PeriodCompletenessResult>(
      identity,
      '$identity|${today.toIso8601String()}|${ledger.revision}',
      () => completeness(window),
    );
  }
}
