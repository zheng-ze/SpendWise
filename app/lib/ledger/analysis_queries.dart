import 'dart:async';

import 'package:domain/domain.dart';
import 'package:flutter/foundation.dart';
import 'package:spendwise/ledger/analysis/analysis_query.dart';
import 'package:spendwise/ledger/analysis/analysis_query_result.dart';
import 'package:spendwise/ledger/analysis/analysis_reads.dart';
import 'package:spendwise/ledger/analysis/insights/insight_rules.dart';
import 'package:spendwise/ledger/analysis_cache.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/ledger/query_memo.dart';

class AnalysisQueries extends ChangeNotifier implements AnalysisReads {
  AnalysisQueries({
    required this.ledger,
    required this.cache,
    required DateTime today,
    InsightRules? rules,
  }) : _today = startOfDayUtc(today),
       _rules = rules ?? InsightRules.defaults {
    ledger.addListener(_onLedgerChanged);
    cache.addListener(_onCacheChanged);
    unawaited(_requestRefresh());
  }

  @protected
  final Ledger ledger;

  @protected
  final AnalysisCache cache;

  final InsightRules _rules;

  DateTime _today;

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

  @override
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

  @override
  AnalysisQueryResult<T> read<T>(AnalysisQuery<T> query) {
    final revision = ledger.revision;
    final key = query is LedgerQuery<T>
        ? (query, revision)
        : (query, revision, _today);
    return _memo.read<T>(
      identity: query,
      key: key,
      revision: revision,
      evaluate: () => _evaluate(query),
      cacheReady:
          query is! ItemsQuery<T> || cache.itemsSourceRevision == revision,
      pendingState: () => _pendingState(revision),
      cacheFailure: () => cache.lastFailure?.error,
    );
  }

  T _evaluate<T>(AnalysisQuery<T> query) {
    return switch (query) {
      LedgerQuery<T>() => query.evaluate(ledger.state),
      DatedLedgerQuery<T>() => query.evaluate(ledger.state, _today),
      ItemsQuery<T>() => query.evaluate(
        ItemsInput(
          ledger: ledger.state,
          items: cache.items,
          today: _today,
          rules: _rules,
        ),
      ),
    };
  }

  AnalysisQueryState _pendingState(int revision) {
    if (cache.isRefreshing(revision)) return AnalysisQueryState.loading;
    final failure = cache.lastFailure;
    if (failure != null && failure.sourceRevision == revision) {
      return AnalysisQueryState.failed;
    }
    return AnalysisQueryState.loading;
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
