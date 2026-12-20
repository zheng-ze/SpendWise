import 'dart:async';

import 'package:analysis/read_models/analysis_item.dart';
import 'package:domain/domain.dart';
import 'package:flutter/foundation.dart';
import 'package:spendwise/boot/app_logger.dart';
import 'package:spendwise/ledger/analysis_compute.dart';

export 'package:spendwise/ledger/analysis_compute.dart';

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

class AnalysisCache extends ChangeNotifier {
  AnalysisCache({AnalysisRunner? runner, AppLogger? logger})
    : _runner = runner ?? isolateComputeRunner,
      _logger = logger ?? defaultAppLogger;

  static const _uncomputedRevision = -1;

  final AnalysisRunner _runner;

  final AppLogger _logger;

  bool _disposed = false;

  List<AnalysisItem> _items = const [];

  int _itemsRevision = 0;

  int _itemsSourceRevision = _uncomputedRevision;

  final Map<int, Future<void>> _pending = {};

  AnalysisCacheFailure? _lastFailure;

  List<AnalysisItem> get items => _items;

  int get itemsRevision => _itemsRevision;

  int get itemsSourceRevision => _itemsSourceRevision;

  AnalysisCacheFailure? get lastFailure => _lastFailure;

  bool isRefreshing(int sourceRevision) => _pending.containsKey(sourceRevision);

  Future<void> refresh(LedgerView state, {required int sourceRevision}) {
    if (_disposed) return Future.value();
    if (sourceRevision == _itemsSourceRevision) return Future.value();
    final running = _pending[sourceRevision];
    if (running != null) return running;

    final captured = state.snapshot();
    final completed = Completer<void>();
    _pending[sourceRevision] = completed.future;
    unawaited(_complete(sourceRevision, captured, completed));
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

      _logger.error(
        'AnalysisCache refresh failed for source revision $request',
        error: error,
        stackTrace: stackTrace,
      );
      final previous = _lastFailure;
      if (previous != null && request < previous.sourceRevision) return;

      _lastFailure = AnalysisCacheFailure(
        error: error,
        stackTrace: stackTrace,
        sourceRevision: request,
      );
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _pending.clear();
    super.dispose();
  }
}
