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

const abandonedStoreTicket = '#794';
const staleBannerTicket = '#795';
const lateBootFailureTicket = '#796';

const _seedAttempts = 3;
const _abandonedCycles = 3;

final _today = DateTime.utc(2026, 3, 14);

enum _RetryPoint {
  duringTimedRetryWait('during the timed-retry wait', GatePoint.beforeBegin),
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

Future<void> _failSeedSave(_Boot boot, GatedSaves gate) async {
  for (var attempt = 1; attempt <= _seedAttempts; attempt++) {
    gate.fail();
    await pumpEventQueue();
    if (attempt < _seedAttempts) await _fireNext(boot.stores.single.clock);
  }
}

Future<(_Boot, GatedSaves)> _bootWithFailedSeed(_RetryPoint point) async {
  final boot = _Boot();
  final gate = GatedSaves(gate: point.gate);
  await boot.launch();
  await boot.connect(0, boot.file.open().interceptWith(gate));
  await _failSeedSave(boot, gate);
  expect(boot.phase, isA<Failed>());
  expect(boot.banner, SaveBannerState.failedWillRetry);
  expect(boot.stores.single.clock.armedCount, 1);
  return (boot, gate);
}

Future<void> _park(_Boot boot, GatedSaves gate, _RetryPoint point) async {
  if (point == _RetryPoint.duringTimedRetryWait) return;
  await _fireNext(boot.stores.single.clock);
  expect(gate.isWaiting, isTrue);
}

Future<void> _resumeOld(_Boot boot, GatedSaves gate, _RetryPoint point) async {
  final clock = boot.stores.first.clock;
  if (point == _RetryPoint.duringTimedRetryWait) {
    if (clock.armedCount > 0) await _fireNext(clock);
    return;
  }
  gate.succeed();
  await pumpEventQueue();
}

Future<void> _driveAbandoned(_RecordingStore store) async {
  for (var i = 0; i < _abandonedCycles * _seedAttempts; i++) {
    if (store.clock.armedCount == 0) return;
    await _fireNext(store.clock);
  }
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
          'boot, stores the seed exactly once', () async {
        final (boot, gate) = await _bootWithFailedSeed(point);
        await _park(boot, gate, point);

        await boot.retry();
        if (resumesFirst) await _resumeOld(boot, gate, point);
        await boot.connect(1);
        if (!resumesFirst) await _resumeOld(boot, gate, point);
        await _driveAbandoned(boot.stores.first);
        final ready = boot.phase as LedgerReady;
        await ready.persistence.flush();

        final seed = seedChanges(today: _today).map(_row).toList();
        expect(await _storedRows(boot.file), unorderedEquals(seed));
      });
    }

    test('known defect $abandonedStoreTicket: the store abandoned by a Retry '
        '${point.label} keeps arming timers and reporting failures', () async {
      final (boot, gate) = await _bootWithFailedSeed(point);
      await _park(boot, gate, point);
      await boot.retry();
      await boot.connect(1);
      await _resumeOld(boot, gate, point);
      final abandoned = boot.stores.first;
      final armed = abandoned.clock.totalArmed;
      final reported = abandoned.reports.length;

      await _driveAbandoned(abandoned);

      expect(boot.phase, isA<LedgerReady>());
      expect(
        abandoned.clock.totalArmed,
        armed + _abandonedCycles * _seedAttempts,
      );
      expect(abandoned.clock.armedCount, 1);
      expect(
        abandoned.reports.skip(reported),
        List.filled(_abandonedCycles, SaveBannerState.failedWillRetry),
      );
    });
  }

  test('known defect $staleBannerTicket: the save banner stays '
      'failedWillRetry after a successful Retry and save', () async {
    final (boot, _) = await _bootWithFailedSeed(
      _RetryPoint.duringTimedRetryWait,
    );
    await boot.retry();
    await boot.connect(1);
    final ready = boot.phase as LedgerReady;

    ready.ledger.replaceContents(ready.ledger.state.snapshot());
    await pumpEventQueue();
    await ready.persistence.flush();

    expect(boot.stores.last.reports, isEmpty);
    expect(boot.banner, SaveBannerState.failedWillRetry);
  });

  test('known defect $lateBootFailureTicket: a first Retry failing after a '
      'second reached Ready overwrites Ready with Failed', () async {
    final boot = _Boot();
    await boot.launch();
    await boot.failConnection(0);
    expect(boot.phase, isA<Failed>());

    await boot.retry();
    await boot.retry();
    await boot.connect(2);
    expect(boot.phase, isA<LedgerReady>());
    await boot.failConnection(1);

    expect(boot.phase, isA<Failed>());
  });
}
