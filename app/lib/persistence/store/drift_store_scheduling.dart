part of 'drift_ledger_store.dart';

typedef _SaveFailure = ({Object error, StackTrace stackTrace});

extension _DriftStoreTimers on DriftLedgerStore {
  void _armDebounce() {
    _debounceTimer?.cancel();
    _retryTimer?.cancel();
    _retryTimer = null;
    _debounceTimer = _armTimer(_debounce, () {
      _debounceTimer = null;
      unawaited(_saveCycle());
    });
  }
}

extension _DriftStoreSaving on DriftLedgerStore {
  void _report(SaveBannerState state) {
    final isClear = state == SaveBannerState.clear;
    if (isClear && !_reportedNonClear) return;
    _reportedNonClear = !isClear;
    _handler?.call(state);
  }

  Future<_SaveFailure?> _saveCycle() {
    final running = _inFlightSave;
    if (running != null) return running;

    final cycle = _runCycle();
    _inFlightSave = cycle;
    return cycle.whenComplete(() => _inFlightSave = null);
  }

  Future<_SaveFailure?> _runCycle() async {
    for (var attempt = 0; ; attempt++) {
      if (_pending.isEmpty && !_seedFlagPending) return null;

      final taken = _pending.length;
      final coalesced = _coalesce(_pending.sublist(0, taken));

      final seedingThisCycle = _seedFlagPending;

      try {
        await db.transaction(() async {
          for (final write in coalesced) {
            await _apply(write);
          }
          if (seedingThisCycle) await _writeSeedFlag();
        });
      } on Object catch (error, stackTrace) {
        if (attempt < _maxRetries) {
          if (!_inTimedRetry) _report(SaveBannerState.retrying);
          await _wait(_retryBackoff);
          continue;
        }
        _report(SaveBannerState.failedWillRetry);
        _armTimedRetry();
        return (error: error, stackTrace: stackTrace);
      }

      _pending.removeRange(0, taken);
      _committed += taken;
      if (seedingThisCycle) _seedFlagPending = false;
      _report(SaveBannerState.clear);
      if (_pending.isNotEmpty && _debounceTimer == null) _armDebounce();
      return null;
    }
  }

  void _armTimedRetry() {
    _retryTimer?.cancel();
    _retryTimer = _armTimer(_retryBackoff, () {
      _retryTimer = null;
      _inTimedRetry = true;
      unawaited(_saveCycle().whenComplete(() => _inTimedRetry = false));
    });
  }

  Future<void> _wait(Duration delay) {
    final completer = Completer<void>();
    _armTimer(delay, completer.complete);
    return completer.future;
  }
}
