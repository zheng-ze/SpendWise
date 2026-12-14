import 'dart:async';

import 'package:domain/domain.dart';
import 'package:flutter/foundation.dart';
import 'package:spendwise/ledger/analysis/analysis_query.dart';
import 'package:spendwise/ledger/analysis/analysis_query_result.dart';
import 'package:spendwise/ledger/analysis/insights/completeness.dart';
import 'package:spendwise/ledger/analysis/insights/insight_rules.dart';
import 'package:spendwise/ledger/analysis_cache.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/ledger/query_memo.dart';

abstract class AnalysisQueriesBase extends ChangeNotifier {
  AnalysisQueriesBase({
    required this.ledger,
    required this.cache,
    required DateTime today,
    InsightRules? rules,
  }) : _today = startOfDayUtc(today),
       rules = rules ?? InsightRules.defaults {
    ledger.addListener(_onLedgerChanged);
    cache.addListener(_onCacheChanged);
    unawaited(_requestRefresh());
  }

  @protected
  final Ledger ledger;

  @protected
  final AnalysisCache cache;

  @protected
  final InsightRules rules;

  DateTime _today;

  @protected
  DateTime get today => _today;

  bool _disposed = false;

  final QueryMemo _memo = QueryMemo();

  // MARK: - Lifecycle

  void setToday(DateTime today) {
    final day = startOfDayUtc(today);
    if (day == _today) return;
    _today = day;
    if (_disposed) return;
    notifyListeners();
  }

  Future<void> retry() {
    final clearedFailures = _memo.clearFailures();
    if (_disposed) return Future.value();
    final wasRefreshing = cache.isRefreshing(ledger.revision);
    final refresh = _requestRefresh();
    final startedRefresh =
        !wasRefreshing && cache.isRefreshing(ledger.revision);
    if (clearedFailures || startedRefresh) notifyListeners();
    return refresh;
  }

  // MARK: - Engine

  AnalysisQueryResult<T> read<T>(AnalysisQuery<T> query) {
    final revision = ledger.revision;
    return switch (query) {
      LedgerQuery<T>() => _memo.read<T>(
        identity: query,
        key: (query, revision),
        revision: revision,
        evaluate: () => query.evaluate(ledger.state),
      ),
      DatedLedgerQuery<T>() => _memo.read<T>(
        identity: query,
        key: (query, revision, _today),
        revision: revision,
        evaluate: () => query.evaluate(ledger.state, _today),
      ),
      ItemsQuery<T>() => _memo.read<T>(
        identity: query,
        key: (query, revision, _today),
        revision: revision,
        evaluate: () => query.evaluate(
          ItemsInput(
            ledger: ledger.state,
            items: cache.items,
            today: _today,
            rules: rules,
          ),
        ),
        cacheReady: cache.itemsSourceRevision == revision,
        pendingState: () => _pendingState(revision),
        cacheFailure: () => cache.lastFailure?.error,
      ),
    };
  }

  @protected
  AnalysisQueryResult<T> readLedgerOnly<T>(
    String identity,
    String key,
    T Function() evaluate,
  ) {
    return _memo.read<T>(
      identity: identity,
      key: key,
      revision: ledger.revision,
      evaluate: evaluate,
    );
  }

  @protected
  AnalysisQueryResult<T> readMixed<T>(String identity, T Function() evaluate) {
    final revision = ledger.revision;
    final key = '$identity|${_today.toIso8601String()}|$revision';
    return _memo.read<T>(
      identity: identity,
      key: key,
      revision: revision,
      evaluate: evaluate,
      cacheReady: cache.itemsSourceRevision == revision,
      pendingState: () => _pendingState(revision),
      cacheFailure: () => cache.lastFailure?.error,
    );
  }

  AnalysisQueryState _pendingState(int revision) {
    if (cache.isRefreshing(revision)) return AnalysisQueryState.loading;
    final failure = cache.lastFailure;
    if (failure != null && failure.sourceRevision == revision) {
      return AnalysisQueryState.failed;
    }
    return AnalysisQueryState.loading;
  }

  // MARK: - Helpers

  @protected
  PeriodCompletenessResult completeness(DateRange window) {
    final first = firstRecordMonth(ledger.state);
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

  // MARK: - Refresh

  void _onLedgerChanged() {
    if (_disposed) return;
    _memo.clearFailures();
    unawaited(_requestRefresh());
    notifyListeners();
  }

  void _onCacheChanged() {
    if (_disposed) return;
    final revision = ledger.revision;
    final failure = cache.lastFailure;
    final settled = cache.itemsSourceRevision == revision;
    if (settled || failure?.sourceRevision == revision) notifyListeners();
  }

  Future<void> _requestRefresh() {
    if (_disposed) return Future.value();
    return cache.refresh(ledger.state, sourceRevision: ledger.revision);
  }

  @override
  void dispose() {
    _disposed = true;
    ledger.removeListener(_onLedgerChanged);
    cache.removeListener(_onCacheChanged);
    _memo.clear();
    super.dispose();
  }
}
