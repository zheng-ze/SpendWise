import 'dart:async';
import 'dart:typed_data';

import 'package:domain/domain.dart';
import 'package:drift/drift.dart' show ApplyInterceptor;
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/boot/app_boot.dart';
import 'package:spendwise/boot/money_manager_import.dart';
import 'package:spendwise/import/money_manager/money_manager_importer.dart';
import 'package:spendwise/persistence/database/ledger_database.dart'
    show LedgerDatabase;
import 'package:spendwise/persistence/store/drift_ledger_store.dart';
import 'package:spendwise/persistence/store/ledger_store.dart';

import '../support/in_memory_ledger_store.dart';
import '../support/persistence_ordering/gated_saves.dart';
import '../support/persistence_ordering/virtual_clock.dart';
import '../support/recording_app_logger.dart';

class _GatedFlushStore extends InMemoryLedgerStore {
  new({super.hasSeeded});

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

const _driveSteps = 40;

Future<void> _driveSaves(
  GatedSaves saves,
  VirtualClock clock, {
  required int failures,
}) async {
  var remaining = failures;
  for (var step = 0; step < _driveSteps; step++) {
    if (saves.isWaiting) {
      remaining-- > 0 ? saves.fail() : saves.succeed();
    } else if (clock.armedCount > 0) {
      clock.fireNext();
    }
    await pumpEventQueue();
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
    (app.phase as LedgerReady).ledger.commands.addAccount(account);

    store.armGate();
    final disposal = app.disposeAndFlush();

    expect(store.flushCompletions, 0);

    store.openGate();
    await disposal;

    expect(store.flushCompletions, 1);
    expect(store.state.moneySources, hasLength(1));
  });

  test('an edit made while the teardown flush runs is saved', () async {
    final store = _SlowAckStore(hasSeeded: true);
    final app = boot(store);
    await app.start();
    final commands = (app.phase as LedgerReady).ledger.commands;

    store.armGate();
    final disposal = app.disposeAndFlush();
    commands.addAccount(account);
    store.openGate();
    await disposal;

    expect(store.state.moneySources, hasLength(1));
  });

  test('an import that fails to save during teardown is rolled back', () async {
    final saves = GatedSaves();
    final clock = VirtualClock();
    final executor = NativeDatabase.memory().interceptWith(saves);
    final database = LedgerDatabase(executor);
    addTearDown(database.close);
    final store = DriftLedgerStore(database, armTimer: clock.arm);
    final app = boot(store);
    await app.start();
    final ready = app.phase as LedgerReady;
    final imported = LedgerState(
      moneySources: {account.id: AccountSource(account)},
    );
    final importer = MoneyManagerImporter(
      ledger: ready.ledger,
      flush: ready.persistence.flush,
      runner: (_) async => ImportBuilt(imported),
    );

    final outcome = importer.run(Uint8List(0));
    await pumpEventQueue();
    final disposal = app.disposeAndFlush();
    await _driveSaves(saves, clock, failures: 3);
    await disposal;

    expect(await outcome, isA<ImportSaveFailed>());
    expect((await store.load()).moneySources, isEmpty);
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

    app.handleLifecycle(AppLifecycleState.paused);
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
      await pumpEventQueue(times: 1);
    }, (error, stackTrace) => zoneErrors.add(error));

    expect(zoneErrors, isEmpty);
  });
}

class _SlowAckStore extends InMemoryLedgerStore {
  new({super.hasSeeded});

  Completer<void>? _gate;

  void armGate() => _gate = Completer<void>();

  void openGate() => _gate?.complete();

  @override
  Future<void> flushNow() async {
    await super.flushNow();
    await _gate?.future;
  }
}

class _FailingFlushStore extends InMemoryLedgerStore {
  new({super.hasSeeded});

  @override
  Future<void> flushNow() async {
    throw StateError('flush failed');
  }
}
