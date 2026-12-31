import 'dart:async';

import 'package:domain/domain.dart';
import 'package:spendwise/boot/save_banner_state.dart';
import 'package:spendwise/persistence/store/drift_ledger_store.dart'
    show PersistenceBarrierFailure, StoreDisposedFailure;
import 'package:spendwise/persistence/store/ledger_store.dart';

class InMemoryLedgerStore implements LedgerStore {
  new({LedgerState? state, bool hasSeeded = false})
    : _state = state ?? LedgerState(),
      _seeded = hasSeeded;

  final LedgerState _state;

  bool _seeded;

  LedgerState get state => _state;

  bool get hasSeeded => _seeded;

  InMemoryLedgerStore reopened() =>
      InMemoryLedgerStore(state: _state, hasSeeded: _seeded);

  final List<List<LedgerChange>> _pending = [];

  final List<List<LedgerChange>> _enqueued = [];

  bool _started = false;

  bool get isStarted => _started;

  SaveErrorHandler? errorHandler;

  bool _disposed = false;

  bool get isDisposed => _disposed;

  List<List<LedgerChange>> get enqueuedBatches =>
      List.unmodifiable(_enqueued.map(List<LedgerChange>.unmodifiable));

  @override
  Future<LedgerState> load() async {
    _checkUsable();
    return _state.snapshot();
  }

  @override
  Future<void> seedIfFirstLaunch(List<LedgerChange> changes) async {
    _checkUsable();
    if (_seeded) return;

    _seeded = true;
    enqueue(changes);
    await flushNow();
  }

  @override
  Future<void> start() async {
    _checkUsable();
    _started = true;
  }

  @override
  void enqueue(List<LedgerChange> changes) {
    _checkUsable();
    if (changes.isEmpty) return;
    _enqueued.add(List<LedgerChange>.of(changes));
    _pending.add(List<LedgerChange>.of(changes));
  }

  @override
  Future<void> flushNow() async {
    _started = true;
    if (_disposed && _pending.isNotEmpty) {
      throw const PersistenceBarrierFailure(
        'The store was disposed with writes still pending.',
      );
    }
    _drain();
  }

  @override
  Future<void> setErrorHandler(SaveErrorHandler handler) async {
    _checkUsable();
    errorHandler = handler;
  }

  @override
  void dispose() {
    _disposed = true;
    errorHandler = null;
  }

  void _checkUsable() {
    if (_disposed) throw const StoreDisposedFailure();
  }

  void _drain() {
    _pending.forEach(_state.apply);
    _pending.clear();
  }
}
