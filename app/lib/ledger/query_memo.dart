import 'package:analysis/analysis_query_result.dart';

const int _defaultMaxRetainedIdentities = 256;

class QueryMemo {
  QueryMemo({this.maxRetained = _defaultMaxRetainedIdentities});

  final int maxRetained;

  final Map<Object, _Stored> _stored = {};

  final Map<Object, Object> _failures = {};

  AnalysisQueryResult<T> read<T>({
    required Object identity,
    required Object key,
    required int revision,
    required T Function() evaluate,
    bool cacheReady = true,
    AnalysisQueryState Function()? pendingState,
    Object? Function()? cacheFailure,
  }) {
    final stored = _touch(identity);
    final cached = stored?.result;
    if (stored != null &&
        stored.key == key &&
        cached is AnalysisQueryResult<T>) {
      return cached;
    }
    if (cacheReady && !_failures.containsKey(key)) {
      final fresh = _evaluate(identity, key, revision, evaluate);
      if (fresh != null) return fresh;
    }
    final previous = cached is AnalysisQueryResult<T> ? cached : null;
    final failed = _failures.containsKey(key);
    final state = failed
        ? AnalysisQueryState.failed
        : pendingState?.call() ?? AnalysisQueryState.loading;
    final failure = state == AnalysisQueryState.failed
        ? _failures[key] ?? cacheFailure?.call()
        : null;
    return AnalysisQueryResult<T>(
      value: previous?.value,
      state: state,
      sourceRevision: previous?.sourceRevision,
      failure: failure,
    );
  }

  bool clearFailures() {
    final hadFailures = _failures.isNotEmpty;
    _failures.clear();
    return hadFailures;
  }

  void clear() {
    _stored.clear();
    _failures.clear();
  }

  AnalysisQueryResult<T>? _evaluate<T>(
    Object identity,
    Object key,
    int revision,
    T Function() evaluate,
  ) {
    try {
      final result = AnalysisQueryResult<T>(
        value: evaluate(),
        state: AnalysisQueryState.ready,
        sourceRevision: revision,
      );
      _retain(identity, _Stored(key, result));
      return result;
    } on Exception catch (error) {
      _failures[key] = error;
      return null;
    }
  }

  _Stored? _touch(Object identity) {
    final stored = _stored.remove(identity);
    if (stored != null) _stored[identity] = stored;
    return stored;
  }

  void _retain(Object identity, _Stored stored) {
    _stored[identity] = stored;
    final excess = _stored.length - maxRetained;
    if (excess <= 0) return;
    for (final oldest in _stored.keys.take(excess).toList()) {
      _stored.remove(oldest);
    }
  }
}

class _Stored {
  _Stored(this.key, this.result);

  final Object key;

  final AnalysisQueryResult<Object?> result;
}
