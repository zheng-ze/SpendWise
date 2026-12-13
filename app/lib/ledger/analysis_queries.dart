import 'dart:async';

import 'package:domain/domain.dart';
import 'package:flutter/foundation.dart';
import 'package:spendwise/ledger/analysis/analysis_query_result.dart';
import 'package:spendwise/ledger/analysis/analysis_reads.dart';
import 'package:spendwise/ledger/analysis/breakdowns/analysis_category_scope.dart';
import 'package:spendwise/ledger/analysis/breakdowns/category_breakdown.dart';
import 'package:spendwise/ledger/analysis/breakdowns/compared_with_usual.dart';
import 'package:spendwise/ledger/analysis/breakdowns/scoped_trend.dart';
import 'package:spendwise/ledger/analysis/budgets/budget_detail.dart';
import 'package:spendwise/ledger/analysis/budgets/budget_forecast.dart';
import 'package:spendwise/ledger/analysis/budgets/budget_overview.dart';
import 'package:spendwise/ledger/analysis/category_detail/category_detail.dart';
import 'package:spendwise/ledger/analysis/category_detail/category_detail_scope.dart';
import 'package:spendwise/ledger/analysis/entry_record.dart';
import 'package:spendwise/ledger/analysis/insights/completeness.dart';
import 'package:spendwise/ledger/analysis/insights/insight_rules.dart';
import 'package:spendwise/ledger/analysis/insights/matched_day_insights.dart';
import 'package:spendwise/ledger/analysis/search.dart';
import 'package:spendwise/ledger/analysis/summaries/biggest_entries.dart';
import 'package:spendwise/ledger/analysis/summaries/by_account.dart';
import 'package:spendwise/ledger/analysis/summaries/calendar.dart';
import 'package:spendwise/ledger/analysis/summaries/day_of_week_pattern.dart';
import 'package:spendwise/ledger/analysis/summaries/fixed_vs_flexible.dart';
import 'package:spendwise/ledger/analysis/summaries/month_pace.dart';
import 'package:spendwise/ledger/analysis/summaries/month_spread.dart';
import 'package:spendwise/ledger/analysis/summaries/payable_cards.dart';
import 'package:spendwise/ledger/analysis/summaries/period_summary.dart';
import 'package:spendwise/ledger/analysis/summaries/register.dart';
import 'package:spendwise/ledger/analysis/summaries/savings_rate.dart';
import 'package:spendwise/ledger/analysis/summaries/today_summary.dart';
import 'package:spendwise/ledger/analysis/summaries/trends_period.dart';
import 'package:spendwise/ledger/analysis/summaries/upcoming.dart';
import 'package:spendwise/ledger/analysis/summaries/week_so_far.dart';
import 'package:spendwise/ledger/analysis/summaries/weeks.dart';
import 'package:spendwise/ledger/analysis/summaries/year_spread.dart';
import 'package:spendwise/ledger/analysis_cache.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/ledger/query_memo.dart';

// MARK: - Parts

part 'analysis_queries_ledger_reads.dart';
part 'analysis_queries_mixed_reads.dart';

// MARK: - Queries

abstract class AnalysisQueriesBase extends ChangeNotifier {
  AnalysisQueriesBase({
    required Ledger ledger,
    required AnalysisCache cache,
    required DateTime today,
    InsightRules? rules,
  }) : _today = startOfDayUtc(today),
       _rules = rules ?? InsightRules.defaults {
    _ledger = ledger;
    _cache = cache;
    _publishedStamp = _cache.itemsSourceRevision;
    _ledger.addListener(_onLedgerChanged);
    _cache.addListener(_onCacheChanged);
    unawaited(_requestRefresh());
  }

  late final Ledger _ledger;

  late final AnalysisCache _cache;

  final InsightRules _rules;

  DateTime _today;

  late int _publishedStamp;

  bool _disposed = false;

  final QueryMemo _memo = QueryMemo();

  final Set<Future<void>> _observed = {};

  final Set<int> _inflight = {};

  // MARK: - Lifecycle

  void setToday(DateTime today) {
    final day = startOfDayUtc(today);
    if (day == _today) return;
    _today = day;
    if (_disposed) return;
    notifyListeners();
  }

  Future<void> retry() {
    _memo.clearFailures();
    if (_disposed) return Future.value();
    final wasInflight = _inflight.contains(_ledger.revision);
    final refresh = _requestRefresh();
    if (!wasInflight && _inflight.contains(_ledger.revision)) {
      notifyListeners();
    }
    return refresh;
  }

  // MARK: - Engine

  AnalysisQueryResult<T> _readLedgerOnly<T>(
    String identity,
    String key,
    T Function() evaluate,
  ) {
    return _memo.read<T>(
      identity: identity,
      key: key,
      revision: _ledger.revision,
      evaluate: evaluate,
    );
  }

  AnalysisQueryResult<T> _readMixed<T>(String identity, T Function() evaluate) {
    final revision = _ledger.revision;
    final stamp = _cache.itemsSourceRevision;
    final key = '$identity|${_today.toIso8601String()}|$revision|$stamp';
    return _memo.read<T>(
      identity: identity,
      key: key,
      revision: revision,
      evaluate: evaluate,
      cacheReady: stamp == revision,
      pendingState: () => _pendingState(revision),
      cacheFailure: () => _cache.lastFailure?.error,
    );
  }

  AnalysisQueryState _pendingState(int revision) {
    if (_inflight.contains(revision)) return AnalysisQueryState.loading;
    final failure = _cache.lastFailure;
    if (failure != null && failure.sourceRevision == revision) {
      return AnalysisQueryState.failed;
    }
    return AnalysisQueryState.loading;
  }

  // MARK: - Helpers

  PeriodCompletenessResult _completeness(DateRange window) {
    final first = firstRecordMonth(_ledger.state);
    return PeriodCompletenessResult(
      window: window,
      firstRecordMonth: first,
      today: _today,
      state: classifyPeriod(
        window: window,
        firstRecordMonth: first,
        today: _today,
      ),
    );
  }

  String _scopeIdentity(Set<String>? sourceIDs) =>
      scopeIdentity(sourceIDs, normalizedID);

  // MARK: - Refresh

  void _onLedgerChanged() {
    if (_disposed) return;
    _memo.clearFailures();
    unawaited(_requestRefresh());
    notifyListeners();
  }

  void _onCacheChanged() {
    if (_disposed) return;
    final stamp = _cache.itemsSourceRevision;
    if (stamp != _ledger.revision || stamp == _publishedStamp) return;
    _publishedStamp = stamp;
    notifyListeners();
  }

  Future<void> _requestRefresh() {
    if (_disposed) return Future.value();
    final request = _ledger.revision;
    final future = _cache.refresh(_ledger.state);
    if (_observed.add(future)) {
      _inflight.add(request);
      unawaited(_settleRefresh(future, request));
    }
    return future;
  }

  Future<void> _settleRefresh(Future<void> future, int request) async {
    await future;
    _observed.remove(future);
    _inflight.remove(request);
    if (_disposed) return;
    if (_cache.itemsSourceRevision == _ledger.revision) return;
    final failure = _cache.lastFailure;
    if (failure != null &&
        failure.sourceRevision == request &&
        request == _ledger.revision) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _ledger.removeListener(_onLedgerChanged);
    _cache.removeListener(_onCacheChanged);
    _memo.clear();
    _observed.clear();
    _inflight.clear();
    super.dispose();
  }
}

class AnalysisQueries extends AnalysisQueriesBase
    with _AnalysisLedgerReads, _AnalysisMixedReads
    implements AnalysisReads {
  AnalysisQueries({
    required super.ledger,
    required super.cache,
    required super.today,
    super.rules,
  });
}
