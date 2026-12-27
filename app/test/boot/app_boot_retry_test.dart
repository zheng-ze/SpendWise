import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/boot/app_boot.dart';
import 'package:spendwise/boot/app_phase.dart';

import '../support/recording_ledger_store.dart';

void main() {
  AppBoot boot(RecordingLedgerStore store) => AppBoot(
    now: () => DateTime.utc(2026),
    createStore: () async => store,
    seedChanges: () => const [],
  );

  test('retryReturnsToLoadingAndRerunsEveryStepInOrder', () async {
    final store = RecordingLedgerStore(hasSeeded: true)
      ..failOn = StoreCall.load;
    final app = boot(store);
    await app.start();
    expect(app.phase, isA<Failed>());

    final phases = <AppPhase>[];
    app.addListener(() => phases.add(app.phase));
    store
      ..failOn = null
      ..calls.clear();

    await app.retry();

    expect(phases.first, isA<Loading>());
    expect(
      store.calls.where((call) => call != StoreCall.start).toList(),
      containsAllInOrder([
        StoreCall.setErrorHandler,
        StoreCall.seedIfFirstLaunch,
        StoreCall.load,
      ]),
    );
  });

  test('retryAfterAFailureThatThenSucceedsReachesReady', () async {
    final store = RecordingLedgerStore(hasSeeded: true)
      ..failOn = StoreCall.load;
    final app = boot(store);
    await app.start();
    expect(app.phase, isA<Failed>());

    store.failOn = null;
    await app.retry();

    expect(app.phase, isA<Ready>());
  });

  test('retryDisposesTheRuntimeFromASuccessfulBoot', () async {
    final store = RecordingLedgerStore(hasSeeded: true);
    final app = boot(store);
    await app.start();
    final stale = app.phase as LedgerReady;

    await app.retry();

    expect(app.phase, isA<Ready>());
    expect((app.phase as LedgerReady).ledger, isNot(same(stale.ledger)));
    expect(
      () => stale.ledger.commands.addAccount(
        Account(name: 'after dispose', type: AccountType.savings),
      ),
      throwsStateError,
    );
  });

  test('retryClosesTheBusFromTheDiscardedRuntime', () async {
    final store = RecordingLedgerStore(hasSeeded: true);
    final app = boot(store);
    await app.start();
    final stale = app.phase as LedgerReady;

    await app.retry();

    expect(
      () => stale.ledger.bus.publish([
        UpsertAccount(
          Account(name: 'after dispose', type: AccountType.savings),
        ),
      ]),
      throwsStateError,
    );
  });

  test(
    'aBootThatFailedAfterMintingTheBusLeavesNothingWiredToTheStore',
    () async {
      final store = RecordingLedgerStore(hasSeeded: true);
      final app = boot(store);
      store.failOn = StoreCall.start;
      await app.start();
      expect(app.phase, isA<Failed>());

      store.failOn = null;
      await app.retry();
      expect(app.phase, isA<Ready>());

      (app.phase as LedgerReady).ledger.commands.addAccount(
        Account(name: 'after retry', type: AccountType.savings),
      );
      await store.flushNow();

      expect(store.state.moneySources, hasLength(1));
    },
  );

  test(
    'aBootThatFailsResolvingPlansDisposesTheReadyRuntimeItMomentarilyHeld',
    () async {
      final store = RecordingLedgerStore(hasSeeded: true);
      LedgerReady? momentarilyReady;
      var throwOnResolve = true;

      final app = AppBoot(
        createStore: () async => store,
        seedChanges: () => const [],
        now: () {
          if (throwOnResolve) throw StateError('resolve failed');
          return DateTime.utc(2026, 8, 12, 9);
        },
      );
      app.addListener(() {
        if (app.phase case final LedgerReady ready) momentarilyReady = ready;
      });

      await app.start();
      expect(app.phase, isA<Failed>());
      final orphaned = momentarilyReady!;

      throwOnResolve = false;
      await app.retry();
      expect(app.phase, isA<Ready>());

      expect(
        () => orphaned.ledger.commands.addAccount(
          Account(name: 'through the orphan', type: AccountType.savings),
        ),
        throwsStateError,
      );
    },
  );

  test('lifecycleActsThroughTheRuntimeFromTheLatestBoot', () async {
    final store = RecordingLedgerStore(hasSeeded: true);
    final app = boot(store);
    await app.start();
    final stale = app.phase as LedgerReady;

    await app.retry();
    store.calls.clear();

    app.handleLifecycle(AppLifecycleState.paused);
    await pumpEventQueue(times: 1);

    expect(store.calls, contains(StoreCall.flushNow));
    expect(
      (app.phase as LedgerReady).persistence,
      isNot(same(stale.persistence)),
    );
  });
}
