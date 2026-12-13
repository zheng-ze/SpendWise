import 'dart:async';

import 'package:domain/domain.dart';
import 'package:flutter/foundation.dart';
import 'package:spendwise/ledger/analysis_compute.dart';
import 'package:spendwise/ledger/event_bus.dart';

export 'package:spendwise/ledger/analysis_compute.dart';

// MARK: - Failures

class AnalysisCacheFailure {
  AnalysisCacheFailure({
    required this.error,
    required this.stackTrace,
    required this.sourceRevision,
  });

  final Object error;

  final StackTrace stackTrace;

  final int sourceRevision;
}

// MARK: - Cache

class AnalysisCache extends ChangeNotifier {
  AnalysisCache({ComputeRunner? runner})
    : _runner = runner ?? isolateComputeRunner;

  static const _uncomputedRevision = -1;

  final ComputeRunner _runner;

  StreamSubscription<List<LedgerChange>>? _subscription;

  EventBus? _bus;

  int Function()? _sourceRevision;

  bool _disposed = false;

  List<AnalysisItem> _items = const [];

  int _revision = 0;

  int _itemsRevision = 0;

  int _itemsSourceRevision = _uncomputedRevision;

  final Map<int, Future<void>> _pending = {};

  AnalysisCacheFailure? _lastFailure;

  List<AnalysisItem> get items => _items;

  int get revision => _revision;

  int get itemsRevision => _itemsRevision;

  int get itemsSourceRevision => _itemsSourceRevision;

  AnalysisCacheFailure? get lastFailure => _lastFailure;

  // MARK: - Lifecycle

  void start(EventBus bus, {int Function()? sourceRevision}) {
    if (identical(_bus, bus)) return;
    if (_bus != null) {
      throw StateError(
        'AnalysisCache is bound to one Ledger bus; create a new cache.',
      );
    }

    _bus = bus;
    _sourceRevision = sourceRevision;
    _subscription = bus.subscribe().listen((_) {
      if (_disposed) return;
      _revision += 1;
      notifyListeners();
    });
  }

  // MARK: - Refresh

  Future<void> refresh(LedgerView state, {int? sourceRevision}) {
    if (_disposed) return Future.value();
    final request = sourceRevision ?? _sourceRevision?.call() ?? _revision;
    if (request == _itemsSourceRevision) return Future.value();
    final running = _pending[request];
    if (running != null) return running;

    final captured = LedgerState(
      moneySources: state.moneySources,
      entries: state.entries,
      binnedEntries: state.binnedEntries,
      categories: state.categories,
      plans: state.plans,
      budgets: state.budgets,
    );
    final completed = Completer<void>();
    _pending[request] = completed.future;
    unawaited(_complete(request, captured, completed));
    return completed.future;
  }

  Future<void> _complete(
    int request,
    LedgerView captured,
    Completer<void> completed,
  ) async {
    await _run(request, captured);
    completed.complete();
  }

  void _forget(int request) => unawaited(_pending.remove(request));

  Future<void> _run(int request, LedgerView captured) async {
    try {
      final computed = await _runner(captured);
      _forget(request);
      if (_disposed || request <= _itemsSourceRevision) return;

      _items = List<AnalysisItem>.unmodifiable(computed);
      _itemsSourceRevision = request;
      _itemsRevision += 1;
      final failure = _lastFailure;
      if (failure != null && failure.sourceRevision <= request) {
        _lastFailure = null;
      }
      notifyListeners();
    } on Object catch (error, stackTrace) {
      _forget(request);
      if (_disposed || request <= _itemsSourceRevision) return;

      final previous = _lastFailure;
      if (previous == null || request >= previous.sourceRevision) {
        _lastFailure = AnalysisCacheFailure(
          error: error,
          stackTrace: stackTrace,
          sourceRevision: request,
        );
      }
      debugPrint(
        'AnalysisCache refresh failed for source revision '
        '$request: $error\n$stackTrace',
      );
    }
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    _pending.clear();
    final cancelled = _subscription?.cancel();
    _subscription = null;
    _bus = null;
    _sourceRevision = null;
    super.dispose();
    await cancelled;
  }
}
