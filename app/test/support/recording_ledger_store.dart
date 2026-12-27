import 'package:domain/domain.dart';
import 'package:spendwise/boot/save_banner_state.dart';

import 'in_memory_ledger_store.dart';

enum StoreCall { setErrorHandler, seedIfFirstLaunch, load, start, flushNow }

String storeCallLabel(StoreCall call) => switch (call) {
  StoreCall.setErrorHandler => 'SetErrorHandler',
  StoreCall.seedIfFirstLaunch => 'SeedIfFirstLaunch',
  StoreCall.load => 'Load',
  StoreCall.start => 'Start',
  StoreCall.flushNow => 'FlushNow',
};

class RecordingLedgerStore extends InMemoryLedgerStore {
  new({super.state, super.hasSeeded});

  final List<StoreCall> calls = [];

  StoreCall? failOn;

  final StateError failure = StateError('store failed');

  void _record(StoreCall call) {
    calls.add(call);
    if (failOn == call) throw failure;
  }

  @override
  Future<void> setErrorHandler(SaveErrorHandler handler) async {
    _record(StoreCall.setErrorHandler);
    await super.setErrorHandler(handler);
  }

  @override
  Future<void> seedIfFirstLaunch(List<LedgerChange> changes) async {
    _record(StoreCall.seedIfFirstLaunch);
    await super.seedIfFirstLaunch(changes);
  }

  @override
  Future<LedgerState> load() async {
    _record(StoreCall.load);
    final state = await super.load();
    return state;
  }

  @override
  Future<void> start() async {
    _record(StoreCall.start);
    await super.start();
  }

  @override
  Future<void> flushNow() async {
    _record(StoreCall.flushNow);
    await super.flushNow();
  }
}
