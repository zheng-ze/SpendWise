import 'dart:async';

import 'package:domain/domain.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:spendwise/boot/app_timer.dart';
import 'package:spendwise/boot/save_banner_state.dart';
import 'package:spendwise/persistence/database/ledger_database.dart' as rows;
import 'package:spendwise/persistence/mappers/mappers.dart';
import 'package:spendwise/persistence/store/ledger_store.dart';

part 'drift_store_loading.dart';
part 'drift_store_scheduling.dart';
part 'drift_store_writes.dart';
part 'store_failures.dart';

const _debounce = Duration(milliseconds: 250);
const _maxRetries = 2;
const _retryBackoff = Duration(milliseconds: 200);

class DriftLedgerStore implements LedgerStore {
  new(this.db, {this._armTimer = armRealTimer});

  final rows.LedgerDatabase db;

  final ArmTimer _armTimer;

  final List<LedgerChange> _pending = [];

  int _committed = 0;

  SaveErrorHandler? _handler;

  bool _started = false;

  AppTimer? _debounceTimer;

  AppTimer? _retryTimer;

  Future<_SaveFailure?>? _inFlightSave;

  bool _reportedNonClear = false;

  bool _inTimedRetry = false;

  bool _seedFlagPending = false;

  bool _disposed = false;

  AppTimer? _backoffTimer;

  Completer<void>? _backoff;

  @visibleForTesting
  int get pendingCount => _pending.length;

  @override
  Future<void> start() async {
    _checkUsable();
    if (_started) return;
    _started = true;
    if (_pending.isNotEmpty) _armDebounce();
  }

  @override
  void enqueue(List<LedgerChange> changes) {
    _checkUsable();
    if (changes.isEmpty) return;
    _pending.addAll(changes);
    if (_started) _armDebounce();
  }

  @override
  Future<void> setErrorHandler(SaveErrorHandler handler) async {
    _checkUsable();
    _handler = handler;
  }

  @override
  void dispose() {
    _disposed = true;
    _handler = null;
    _debounceTimer?.cancel();
    _retryTimer?.cancel();
    _backoffTimer?.cancel();
    _endBackoff();
  }

  void _checkUsable() {
    if (_disposed) throw const StoreDisposedFailure();
  }

  @override
  Future<LedgerState> load() async {
    _checkUsable();
    final changes = await loadChanges(db);
    return LedgerState.replaying(changes);
  }

  @override
  Future<void> seedIfFirstLaunch(List<LedgerChange> changes) async {
    _checkUsable();
    final meta = await db.select(db.storeMeta).getSingleOrNull();
    if (meta?.hasSeeded ?? false) return;

    _seedFlagPending = true;
    enqueue(changes);
    await flushNow();
  }

  @override
  Future<void> flushNow() async {
    _started = true;
    final target = _committed + _pending.length;
    _debounceTimer?.cancel();
    _debounceTimer = null;
    await _inFlightSave;

    while (_committed < target) {
      if (_disposed) {
        throw const PersistenceBarrierFailure(
          'The store was disposed with writes still pending.',
        );
      }
      final failure = await _saveCycle();
      if (failure != null) {
        throw PersistenceBarrierFailure(
          'The persistence barrier gave up with writes still pending.',
          cause: failure.error,
          stackTrace: failure.stackTrace,
        );
      }
    }
  }
}
