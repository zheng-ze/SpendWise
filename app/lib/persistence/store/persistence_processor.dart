import 'dart:async';

import 'package:domain/domain.dart';
import 'package:spendwise/ledger/event_bus.dart';
import 'package:spendwise/persistence/store/drift_ledger_store.dart'
    show PersistenceBarrierFailure;
import 'package:spendwise/persistence/store/ledger_store.dart';

class PersistenceProcessor {
  new({required this.store, required this.bus});

  final LedgerStore store;

  final EventBus bus;

  StreamSubscription<List<LedgerChange>>? _subscription;

  bool _forwardedSinceFlush = false;

  Future<void> start() async {
    _subscription ??= bus.subscribe().listen(_forward);
    await store.start();
  }

  void _forward(List<LedgerChange> changes) {
    _forwardedSinceFlush = true;
    store.enqueue(changes);
  }

  Future<void> flush() => store.flushNow();

  Future<void> flushUntilIdle() async {
    do {
      _forwardedSinceFlush = false;
      try {
        await flush();
      } on PersistenceBarrierFailure {
        if (!_forwardedSinceFlush) rethrow;
      }
    } while (_forwardedSinceFlush);
  }

  Future<void> dispose() async {
    await _subscription?.cancel();
    _subscription = null;
  }
}
