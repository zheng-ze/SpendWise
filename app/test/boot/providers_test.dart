import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/boot/analysis_runtime.dart';
import 'package:spendwise/boot/app_bindings.dart';
import 'package:spendwise/boot/app_phase.dart';
import 'package:spendwise/boot/ledger_runtime.dart';
import 'package:spendwise/boot/persistence_providers.dart';
import 'package:spendwise/boot/save_banner_state.dart';
import 'package:spendwise/boot/save_state.dart';
import 'package:spendwise/ledger/ledger_session.dart';
import 'package:test_support/test_support.dart';

import '../support/boot_ready.dart';
import '../support/in_memory_ledger_store.dart';

ProviderContainer _containerFor(InMemoryLedgerStore store) {
  TestWidgetsFlutterBinding.ensureInitialized();
  final container = ProviderContainer(
    overrides: [
      storeProvider.overrideWithValue(store),
      databaseConnectionProvider.overrideWith(
        (ref) async => NativeDatabase.memory(),
      ),
      ...appBindings(),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

LedgerSession _readySession(ProviderContainer container) {
  final session = container.read(ledgerSessionProvider);
  expect(session, isNotNull);
  if (session == null) {
    throw StateError('Expected a ready ledger session.');
  }
  return session;
}

void main() {
  test('anOverrideStillWinsOverTheRealStore', () {
    final store = InMemoryLedgerStore(hasSeeded: true);
    final container = _containerFor(store);

    expect(container.read(storeProvider), same(store));
  });

  test('overridingTheStoreLetsBootReachReady', () async {
    final container = _containerFor(InMemoryLedgerStore(hasSeeded: true));

    final ready = await readyPhase(container);

    expect(ready, isA<Ready>());
  });

  test('analysisCacheIsNullUntilTheLedgerIsReachable', () async {
    final container = _containerFor(InMemoryLedgerStore(hasSeeded: true));

    expect(container.read(ledgerProvider), isNull);
    expect(container.read(ledgerSessionProvider), isNull);

    await readyPhase(container);

    expect(container.read(ledgerSessionProvider), isNotNull);
  });

  test('saveStateReceivesASaveStateFromTheStore', () async {
    final store = InMemoryLedgerStore(hasSeeded: true);
    final container = _containerFor(store);
    await readyPhase(container);

    store.errorHandler!(SaveBannerState.retrying);

    expect(container.read(saveStateProvider), SaveBannerState.retrying);
  });

  test('disposingTheContainerDisposesWhatTheProvidersOwn', () async {
    final container = _containerFor(InMemoryLedgerStore(hasSeeded: true));
    final ready = await readyPhase(container);
    final cache = _readySession(container).analysisCache;

    container.dispose();
    await pumpEventQueue(times: 1);

    expect(() => cache.addListener(() {}), throwsFlutterError);
    expect(
      () => ready.ledger.commands.addAccount(testAccount()),
      throwsFlutterError,
    );
  });
}
