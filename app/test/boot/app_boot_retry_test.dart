import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/boot/app_boot.dart';
import 'package:spendwise/boot/app_phase.dart';

import '../support/recording_ledger_store.dart';

class _Stores {
  StoreCall? failOn;

  late RecordingLedgerStore latest;

  Future<RecordingLedgerStore> create() async =>
      latest = RecordingLedgerStore(hasSeeded: true)..failOn = failOn;
}

void main() {
  AppBoot boot(_Stores stores) => AppBoot(
    now: () => DateTime.utc(2026),
    createStore: stores.create,
    seedChanges: () => const [],
  );

  test('retryReturnsToLoadingAndRerunsEveryStepInOrder', () async {
    final stores = _Stores()..failOn = StoreCall.load;
    final app = boot(stores);
    await app.start();
    expect(app.phase, isA<Failed>());

    final phases = <AppPhase>[];
    app.addListener(() => phases.add(app.phase));
    stores.failOn = null;

    await app.retry();

    expect(phases.first, isA<Loading>());
    expect(
      stores.latest.calls.where((call) => call != StoreCall.start).toList(),
      containsAllInOrder([
        StoreCall.setErrorHandler,
        StoreCall.seedIfFirstLaunch,
        StoreCall.load,
      ]),
    );
  });

  test('retryAfterAFailureThatThenSucceedsReachesReady', () async {
    final stores = _Stores()..failOn = StoreCall.load;
    final app = boot(stores);
    await app.start();
    expect(app.phase, isA<Failed>());

    stores.failOn = null;
    await app.retry();

    expect(app.phase, isA<Ready>());
  });

  test('retryDisposesTheRuntimeFromASuccessfulBoot', () async {
    final stores = _Stores();
    final app = boot(stores);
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
    final stores = _Stores();
    final app = boot(stores);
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
      final stores = _Stores();
      final app = boot(stores);
      stores.failOn = StoreCall.start;
      await app.start();
      expect(app.phase, isA<Failed>());

      stores.failOn = null;
      await app.retry();
      expect(app.phase, isA<Ready>());

      (app.phase as LedgerReady).ledger.commands.addAccount(
        Account(name: 'after retry', type: AccountType.savings),
      );
      await stores.latest.flushNow();

      expect(stores.latest.state.moneySources, hasLength(1));
    },
  );

  test(
    'aBootThatFailsResolvingPlansDisposesTheReadyRuntimeItMomentarilyHeld',
    () async {
      final stores = _Stores();
      LedgerReady? momentarilyReady;
      var throwOnResolve = true;

      final app = AppBoot(
        createStore: stores.create,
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
    final stores = _Stores();
    final app = boot(stores);
    await app.start();
    final stale = app.phase as LedgerReady;

    await app.retry();
    stores.latest.calls.clear();

    app.handleLifecycle(AppLifecycleState.paused);
    await pumpEventQueue(times: 1);

    expect(stores.latest.calls, contains(StoreCall.flushNow));
    expect(
      (app.phase as LedgerReady).persistence,
      isNot(same(stale.persistence)),
    );
  });
}
