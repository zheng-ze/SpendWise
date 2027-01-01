import 'dart:async';

import 'package:domain/domain.dart';
import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/boot/app_boot.dart';
import 'package:spendwise/boot/app_boot_provider.dart';
import 'package:spendwise/boot/app_phase.dart';
import 'package:spendwise/boot/clock_providers.dart';
import 'package:spendwise/boot/persistence_providers.dart';
import 'package:spendwise/boot/save_banner_state.dart';
import 'package:spendwise/boot/save_state.dart';
import 'package:spendwise/boot/seed_data.dart';
import 'package:spendwise/persistence/database/ledger_database.dart'
    show LedgerDatabase;
import 'package:spendwise/persistence/store/drift_ledger_store.dart';

import '../support/ledger_database_file.dart';
import '../support/persistence_ordering/gated_saves.dart';
import '../support/persistence_ordering/virtual_clock.dart';

const _saveAttempts = 3;

final _today = DateTime.utc(2026, 3, 14);

enum _RetryPoint {
  duringBackoff('during the retry backoff', GatePoint.beforeBegin),
  beforeBegin('with its save parked before BEGIN', GatePoint.beforeBegin),
  beforeCommit('with its save parked before COMMIT', GatePoint.beforeCommit);

  new(this.label, this.gate);

  final String label;
  final GatePoint gate;
}

class _RecordingStore extends DriftLedgerStore {
  new(super.db, this.clock) : super(armTimer: clock.arm);

  final VirtualClock clock;

  final List<SaveBannerState> reports = [];

  @override
  Future<void> setErrorHandler(SaveErrorHandler handler) =>
      super.setErrorHandler((state) {
        reports.add(state);
        handler(state);
      });
}

class _ConnectionFailure implements Exception {
  const new();
}

class _Boot {
  new() {
    TestWidgetsFlutterBinding.ensureInitialized();
    addTearDown(file.delete);
    container = ProviderContainer(
      overrides: [
        databaseConnectionProvider.overrideWith((ref) => _openConnection()),
        storeProvider.overrideWith(_buildStore),
        clockProvider.overrideWithValue(() => _today),
      ],
    );
    addTearDown(container.dispose);
  }

  final LedgerDatabaseFile file = LedgerDatabaseFile.create();

  final List<Completer<QueryExecutor>> _requests = [];

  final List<_RecordingStore> stores = [];

  late final ProviderContainer container;

  AppPhase get phase => container.read(appBootProvider);

  SaveBannerState get banner => container.read(saveStateProvider);

  _RecordingStore _buildStore(Ref ref) {
    final database = ref.watch(ledgerDatabaseProvider);
    final store = _RecordingStore(database, VirtualClock());
    stores.add(store);
    return store;
  }

  Future<QueryExecutor> _openConnection() {
    final request = Completer<QueryExecutor>();
    _requests.add(request);
    return request.future;
  }

  Future<void> launch() async {
    container.read(appBootProvider);
    await pumpEventQueue();
  }

  Future<void> retry() async {
    unawaited(container.read(appBootProvider.notifier).retry());
    await pumpEventQueue();
  }

  Future<void> connect(int request, [QueryExecutor? executor]) async {
    _requests[request].complete(executor ?? file.open());
    await pumpEventQueue();
  }

  Future<void> failConnection(int request) async {
    _requests[request].completeError(const _ConnectionFailure());
    await pumpEventQueue();
  }
}

Future<void> _fireNext(VirtualClock clock) async {
  clock.fireNext();
  await pumpEventQueue();
}

Future<void> _failSaveCycle(VirtualClock clock, GatedSaves gate) async {
  for (var attempt = 1; attempt <= _saveAttempts; attempt++) {
    gate.fail();
    await pumpEventQueue();
    if (attempt < _saveAttempts) await _fireNext(clock);
  }
}

Future<(_Boot, GatedSaves)> _bootSaving(_RetryPoint point) async {
  final boot = _Boot();
  final gate = GatedSaves(gate: point.gate);
  await boot.launch();
  await boot.connect(0, boot.file.open().interceptWith(gate));
  if (point == _RetryPoint.duringBackoff) {
    gate.fail();
    await pumpEventQueue();
  }
  expect(boot.phase, isA<Loading>());
  return (boot, gate);
}

Future<_Boot> _bootWithFailedSeed() async {
  final (boot, gate) = await _bootSaving(_RetryPoint.beforeBegin);
  await _failSaveCycle(boot.stores.single.clock, gate);
  expect(boot.phase, isA<Failed>());
  expect(boot.banner, SaveBannerState.failedWillRetry);
  return boot;
}

Future<void> _resumeOld(GatedSaves gate) async {
  if (!gate.isWaiting) return;
  gate.succeed();
  await pumpEventQueue();
}

Object _row(LedgerChange change) => switch (change) {
  UpsertAccount(:final account) => ('account', account.name),
  UpsertPocket(:final pocket) => ('pocket', pocket.name),
  UpsertCategory(:final category) => ('category', category.name),
  UpsertEntry(:final entry) => ('entry', entry.name, entry.amount, entry.date),
  UpsertPlan(:final plan) => ('plan', plan.template.name),
  UpsertBudget(:final budget) => ('budget', budget.limit),
  DeleteMoneySource() ||
  DeleteCategory() ||
  DeleteEntry() ||
  DeletePlan() ||
  DeleteBudget() => ('delete', change.targetID),
};

Future<List<Object>> _storedRows(LedgerDatabaseFile file) async {
  final database = LedgerDatabase(file.open());
  addTearDown(database.close);
  final changes = await loadChanges(database);
  return changes.map(_row).toList();
}

void main() {
  for (final point in _RetryPoint.values) {
    for (final resumesFirst in [true, false]) {
      final order = resumesFirst ? 'before' : 'after';
      test('a Retry ${point.label}, the old save resuming $order the new '
          'boot, stores the seed once and silences the old store', () async {
        final (boot, gate) = await _bootSaving(point);
        final abandoned = boot.stores.first;

        await boot.retry();
        final armed = abandoned.clock.totalArmed;
        final reported = abandoned.reports.length;
        if (resumesFirst) await _resumeOld(gate);
        await boot.connect(1);
        if (!resumesFirst) await _resumeOld(gate);
        final ready = boot.phase as LedgerReady;
        await ready.persistence.flush();

        final seed = seedChanges(today: _today).map(_row).toList();
        expect(await _storedRows(boot.file), unorderedEquals(seed));
        expect(abandoned.clock.totalArmed, armed);
        expect(abandoned.clock.armedCount, 0);
        expect(abandoned.reports, hasLength(reported));
      });
    }
  }

  test('a failed boot leaves its store with no timer and nothing more to '
      'report, before and after Retry', () async {
    final boot = await _bootWithFailedSeed();
    final abandoned = boot.stores.single;
    final reported = abandoned.reports.length;
    expect(abandoned.clock.armedCount, 0);

    await boot.retry();
    await boot.connect(1);

    expect(boot.phase, isA<LedgerReady>());
    expect(abandoned.clock.armedCount, 0);
    expect(abandoned.reports, hasLength(reported));
  });

  test(
    'a successful Retry clears the save banner of the failed boot',
    () async {
      final boot = await _bootWithFailedSeed();

      await boot.retry();
      await boot.connect(1);

      expect(boot.phase, isA<LedgerReady>());
      expect(boot.banner, SaveBannerState.clear);
    },
  );

  test(
    'a save failing after a successful Retry shows the banner again',
    () async {
      final boot = await _bootWithFailedSeed();
      final gate = GatedSaves();
      await boot.retry();
      await boot.connect(1, boot.file.open().interceptWith(gate));
      gate.succeed();
      await pumpEventQueue();
      final ready = boot.phase as LedgerReady;
      final clock = boot.stores.last.clock;

      await ready.ledger.runExclusive(
        (replace) async => replace(ready.ledger.state.snapshot()),
      );
      await pumpEventQueue();
      await _fireNext(clock);
      await _failSaveCycle(clock, gate);

      expect(boot.banner, SaveBannerState.failedWillRetry);
    },
  );

  test(
    'a first Retry failing after a second reached Ready leaves Ready',
    () async {
      final boot = _Boot();
      await boot.launch();
      await boot.failConnection(0);
      expect(boot.phase, isA<Failed>());

      await boot.retry();
      await boot.retry();
      await boot.connect(2);
      expect(boot.phase, isA<LedgerReady>());
      await boot.failConnection(1);

      expect(boot.phase, isA<LedgerReady>());
    },
  );
}
