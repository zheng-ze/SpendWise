import 'dart:async';

import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/boot/app_boot.dart';
import 'package:spendwise/boot/app_phase.dart';
import 'package:spendwise/persistence/store/ledger_store.dart';

import '../support/in_memory_ledger_store.dart';
import '../support/recording_app_logger.dart';

class _GatedFlushStore extends InMemoryLedgerStore {
  _GatedFlushStore({super.hasSeeded});

  Completer<void>? _gate;

  int flushCompletions = 0;

  void armGate() => _gate = Completer<void>();

  void openGate() => _gate?.complete();

  @override
  Future<void> flushNow() async {
    final gate = _gate;
    if (gate != null) await gate.future;
    await super.flushNow();
    flushCompletions += 1;
  }
}

void main() {
  final account = Account(name: 'after boot', type: AccountType.savings);

  AppBoot boot(LedgerStore store, {RecordingAppLogger? logger}) => AppBoot(
    now: () => DateTime.utc(2026),
    createStore: () async => store,
    seedChanges: () => const [],
    logger: logger ?? RecordingAppLogger(),
  );

  test('disposeAndFlushWaitsForAFlushInFlightSoTheWriteSurvives', () async {
    final store = _GatedFlushStore(hasSeeded: true);
    final app = boot(store);
    await app.start();
    (app.phase as Ready).ledger.commands.addAccount(account);

    store.armGate();
    final disposal = app.disposeAndFlush();

    expect(store.flushCompletions, 0);

    store.openGate();
    await disposal;

    expect(store.flushCompletions, 1);
    expect(store.state.moneySources, hasLength(1));
  });

  test('disposeAndFlushIsSafeToCallTwice', () async {
    final store = _GatedFlushStore(hasSeeded: true);
    final app = boot(store);
    await app.start();

    await app.disposeAndFlush();
    await app.disposeAndFlush();

    expect(store.flushCompletions, 1);
  });

  test(
    'disposeAndFlushLeavesTheProviderContainersOwnDisposeCallHarmless',
    () async {
      final store = _GatedFlushStore(hasSeeded: true);
      final app = boot(store);
      await app.start();

      await app.disposeAndFlush();

      expect(app.dispose, returnsNormally);
    },
  );

  test('aFlushErrorDuringDisposeAndFlushIsLoggedAndTheBootCompletes', () async {
    final logger = RecordingAppLogger();
    final app = boot(_FailingFlushStore(hasSeeded: true), logger: logger);
    await app.start();

    await app.disposeAndFlush();

    expect(logger.errors.single.message, 'AppBoot teardown flush failed');
    expect(logger.errors.single.error, isA<StateError>());
  });

  test('aFlushErrorWhenTheAppIsBackgroundedIsLogged', () async {
    final logger = RecordingAppLogger();
    final app = boot(_FailingFlushStore(hasSeeded: true), logger: logger);
    await app.start();

    app.didChangeAppLifecycleState(AppLifecycleState.paused);
    await pumpEventQueue();

    expect(
      logger.errors.map((entry) => entry.message),
      contains('AppBoot backgrounding flush failed'),
    );
  });

  test('aFlushErrorDuringSynchronousDisposeIsLogged', () async {
    final logger = RecordingAppLogger();
    final app = boot(_FailingFlushStore(hasSeeded: true), logger: logger);
    await app.start();

    app.dispose();
    await pumpEventQueue();

    expect(
      logger.errors.map((entry) => entry.message),
      contains('AppBoot teardown flush failed'),
    );
  });

  test('aFlushErrorDuringSynchronousDisposeIsCaughtNotUnhandled', () async {
    final store = _FailingFlushStore(hasSeeded: true);
    final app = boot(store);
    await app.start();

    final zoneErrors = <Object>[];
    await runZonedGuarded(() async {
      app.dispose();
      await Future<void>.delayed(Duration.zero);
    }, (error, stackTrace) => zoneErrors.add(error));

    expect(zoneErrors, isEmpty);
  });
}

class _FailingFlushStore extends InMemoryLedgerStore {
  _FailingFlushStore({super.hasSeeded});

  @override
  Future<void> flushNow() async {
    throw StateError('flush failed');
  }
}
