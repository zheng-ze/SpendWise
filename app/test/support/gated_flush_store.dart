import 'dart:async';

import 'recording_ledger_store.dart';

class GatedFlushStore extends RecordingLedgerStore {
  new({super.hasSeeded});

  Completer<void>? _gate;

  int flushCompletions = 0;

  void armGate() => _gate = Completer<void>();

  void openGate() => _gate?.complete();

  @override
  Future<void> flushNow() async {
    await _gate?.future;
    await super.flushNow();
    flushCompletions += 1;
  }
}
