import 'package:spendwise/ledger/event_bus.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/persistence/store/ledger_store.dart';
import 'package:spendwise/persistence/store/persistence_processor.dart';

typedef GuardedFlush = Future<void> Function(Future<void> Function() flush);

class BootAttempt {
  new({required this.guardedFlush});

  final GuardedFlush guardedFlush;

  LedgerStore? store;

  EventBus? bus;

  PersistenceProcessor? persistence;

  Ledger? ledger;

  bool _isReleased = false;

  bool get isReleased => _isReleased;

  Future<void> release() async {
    _isReleased = true;
    try {
      final wired = persistence;
      if (wired != null) await _unwire(wired);
      ledger?.dispose();
    } finally {
      store?.dispose();
    }
  }

  Future<void> _unwire(PersistenceProcessor wired) async {
    await guardedFlush(wired.flushUntilIdle);
    await bus?.dispose();
    await wired.dispose();
  }
}
