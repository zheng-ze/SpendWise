import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/boot/app_boot.dart';
import 'package:spendwise/boot/app_logger.dart';
import 'package:spendwise/boot/app_phase.dart';
import 'package:spendwise/persistence/store/ledger_store.dart';
import 'package:test_support/test_support.dart';

import '../support/enum_labels.dart';
import '../support/recording_ledger_store.dart';

List<LedgerChange> _seed(Account account) => [UpsertAccount(account)];

AppBoot _boot(
  RecordingLedgerStore store, {
  List<LedgerChange> seed = const [],
}) => AppBoot(
  now: () => DateTime.utc(2026),
  createStore: () async => store,
  seedChanges: () => seed,
);

class _RecordingLogger implements AppLogger {
  final errors = <({String message, Object? error})>[];

  @override
  void error(String message, {Object? error, StackTrace? stackTrace}) {
    errors.add((message: message, error: error));
  }
}

void main() {
  test('storeIsWiredForErrorsBeforeSeedingAndSeededBeforeLoad', () async {
    final store = RecordingLedgerStore();

    await _boot(store, seed: _seed(testAccount())).start();

    expect(
      store.calls.where((call) => call != StoreCall.start).toList(),
      containsAllInOrder([
        StoreCall.setErrorHandler,
        StoreCall.seedIfFirstLaunch,
        StoreCall.load,
      ]),
    );
  });

  test('readyCarriesTheLoadedState', () async {
    final account = testAccount(name: 'loaded');
    final store = RecordingLedgerStore(
      state: LedgerState(
        moneySources: {account.id: MoneySource.account(account)},
      ),
      hasSeeded: true,
    );

    final boot = _boot(store);
    await boot.start();

    final phase = boot.phase;
    expect(phase, isA<Ready>());
    expect((phase as Ready).ledger.state.moneySources, contains(account.id));
  });

  test('processorIsStartedBeforeReady', () async {
    final store = RecordingLedgerStore();

    final boot = _boot(store);
    await boot.start();

    expect(store.isStarted, isTrue);
    expect((boot.phase as Ready).persistence.store, same(store));
  });

  test('phaseIsLoadingUntilStartCompletes', () async {
    final store = RecordingLedgerStore();
    final boot = _boot(store);

    expect(boot.phase, isA<Loading>());

    final pending = boot.start();
    expect(boot.phase, isA<Loading>());

    await pending;
    expect(boot.phase, isA<Ready>());
  });

  group('a throw at any step lands in failed', () {
    for (final step in StoreCall.values) {
      test('failsWhen${storeCallLabel(step)}Throws', () async {
        final store = RecordingLedgerStore()..failOn = step;

        final boot = _boot(store, seed: _seed(testAccount()));
        await boot.start();

        final phase = boot.phase;
        expect(phase, isA<Failed>());
        expect((phase as Failed).error, same(store.failure));
      });
    }
  });

  test('failsWhenStoreCreationThrows', () async {
    final failure = StateError('no store');
    final boot = AppBoot(
      now: () => DateTime.utc(2026),
      createStore: () async => throw failure,
      seedChanges: () => const [],
    );

    await boot.start();

    expect((boot.phase as Failed).error, same(failure));
  });

  test('logsTheFailureWhenStoreCreationThrows', () async {
    final failure = StateError('no store');
    final logger = _RecordingLogger();
    final boot = AppBoot(
      now: () => DateTime.utc(2026),
      createStore: () async => throw failure,
      seedChanges: () => const [],
      logger: logger,
    );

    await boot.start();

    expect(logger.errors.single.error, same(failure));
  });

  test('failsWhenSeedBuilderThrows', () async {
    final failure = StateError('bad seed');
    final store = RecordingLedgerStore();
    final boot = AppBoot(
      now: () => DateTime.utc(2026),
      createStore: () async => store,
      seedChanges: () => throw failure,
    );

    await boot.start();

    expect((boot.phase as Failed).error, same(failure));
    expect(store.calls, isNot(contains(StoreCall.load)));
  });

  test('mutationThroughTheBootedLedgerReachesTheStore', () async {
    final store = RecordingLedgerStore(hasSeeded: true);
    final boot = _boot(store);
    await boot.start();

    final ready = boot.phase as Ready;
    final account = testAccount(name: 'after boot');
    ready.ledger.commands.addAccount(account);
    await ready.persistence.flush();

    expect(store.state.moneySources, contains(account.id));
  });

  test('saveFailuresFromTheStoreReachTheHandler', () async {
    final store = RecordingLedgerStore(hasSeeded: true);
    final states = <SaveBannerState>[];
    final boot = AppBoot(
      now: () => DateTime.utc(2026),
      createStore: () async => store,
      seedChanges: () => const [],
      onSaveState: states.add,
    );
    await boot.start();

    store.errorHandler!(SaveBannerState.retrying);

    expect(states, [SaveBannerState.retrying]);
  });

  test('seedSaveFailureSurfacesThroughTheErrorHandler', () async {
    final states = <SaveBannerState>[];
    final store = _SeedFailingStore();
    final boot = AppBoot(
      now: () => DateTime.utc(2026),
      createStore: () async => store,
      seedChanges: () => _seed(testAccount()),
      onSaveState: states.add,
    );

    await boot.start();

    expect(states, [SaveBannerState.failedWillRetry]);
  });
}

class _SeedFailingStore extends RecordingLedgerStore {
  @override
  Future<void> seedIfFirstLaunch(List<LedgerChange> changes) async {
    errorHandler?.call(SaveBannerState.failedWillRetry);
    return super.seedIfFirstLaunch(changes);
  }
}
