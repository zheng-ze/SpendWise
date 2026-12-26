import 'package:domain/domain.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/boot/analysis_runtime.dart';
import 'package:spendwise/boot/ledger_runtime.dart';
import 'package:spendwise/ledger/analysis_cache.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/ledger/ledger_session.dart';

import 'ledger_overrides.dart';

class CountingLedger extends Ledger {
  new({super.state});

  int listeners = 0;

  @override
  void addListener(VoidCallback listener) {
    listeners++;
    super.addListener(listener);
  }

  @override
  void removeListener(VoidCallback listener) {
    listeners--;
    super.removeListener(listener);
  }
}

class CountingCache extends AnalysisCache {
  new({super.runner});

  int listeners = 0;

  @override
  void addListener(VoidCallback listener) {
    listeners++;
    super.addListener(listener);
  }

  @override
  void removeListener(VoidCallback listener) {
    listeners--;
    super.removeListener(listener);
  }
}

class SessionHolder extends Notifier<LedgerSession?> {
  @override
  LedgerSession? build() => null;

  LedgerSession? get session => state;

  set session(LedgerSession? value) => state = value;
}

final sessionHolderProvider = NotifierProvider<SessionHolder, LedgerSession?>(
  SessionHolder.new,
);

class Counted {
  new(this.ledger, this.cache);

  final CountingLedger ledger;
  final CountingCache cache;

  LedgerSession get session =>
      LedgerSession(ledger: ledger, analysisCache: cache);
}

Counted countedSession({
  required LedgerState state,
  AnalysisRunner runner = syncComputeRunner,
}) {
  final ledger = CountingLedger(state: state);
  final cache = CountingCache(runner: runner);
  addTearDown(cache.dispose);
  return Counted(ledger, cache);
}

ProviderContainer containerFor(
  LedgerSession Function() session, {
  List<Override> overrides = const [],
}) {
  final container = ProviderContainer(
    overrides: [
      ...ledgerOverridesFrom(
        ledgerProvider.overrideWith(
          (ref) => ref.watch(sessionHolderProvider)?.ledger,
        ),
      ),
      ...analysisOverrides(),
      ledgerSessionProvider.overrideWith(
        (ref) => ref.watch(sessionHolderProvider),
      ),
      ...overrides,
    ],
  );
  addTearDown(container.dispose);
  container.read(sessionHolderProvider.notifier).session = session();
  return container;
}
