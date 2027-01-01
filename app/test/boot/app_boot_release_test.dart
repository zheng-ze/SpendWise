import 'dart:async';
import 'dart:ui';

import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/boot/app_boot.dart';
import 'package:spendwise/boot/app_phase.dart';
import 'package:spendwise/boot/save_banner_state.dart';

import '../support/gated_flush_store.dart';
import '../support/recording_app_logger.dart';
import '../support/recording_ledger_store.dart';

class _GatedStore extends GatedFlushStore {
  new() : super(hasSeeded: true);

  Completer<void>? loadGate;

  bool flushedBeforeDispose = false;

  @override
  Future<LedgerState> load() async {
    await loadGate?.future;
    final state = await super.load();
    return state;
  }

  @override
  void dispose() {
    flushedBeforeDispose = flushCompletions > 0;
    super.dispose();
  }
}

class _Harness {
  final List<_GatedStore> stores = [];

  final List<SaveBannerState> reports = [];

  final RecordingAppLogger logger = RecordingAppLogger();

  Completer<void>? createGate;

  int retries = 0;

  void Function()? prepareRetry;

  void Function(_GatedStore store) configure = (_) {};

  late final AppBoot app = AppBoot(
    now: () => DateTime.utc(2026),
    createStore: _create,
    seedChanges: () => const [],
    logger: logger,
    onSaveState: reports.add,
    onRetry: _onRetry,
  );

  void _onRetry() {
    retries++;
    prepareRetry?.call();
  }

  Future<_GatedStore> _create() async {
    final gate = createGate;
    final store = _GatedStore();
    configure(store);
    stores.add(store);
    await gate?.future;
    return store;
  }
}

void main() {
  test('a running app flushes before its store is disposed', () async {
    final harness = _Harness();
    await harness.app.start();

    await harness.app.disposeAndFlush();

    final store = harness.stores.single;
    expect(store.isDisposed, isTrue);
    expect(store.flushedBeforeDispose, isTrue);
  });

  test('a store is disposed even when the teardown flush fails', () async {
    final harness = _Harness();
    await harness.app.start();
    harness.stores.single.failOn = StoreCall.flushNow;

    await harness.app.disposeAndFlush();

    expect(harness.stores.single.isDisposed, isTrue);
    expect(
      harness.logger.errors.single.message,
      'AppBoot teardown flush failed',
    );
  });

  test('a store is disposed when another part of teardown throws', () async {
    final harness = _Harness();
    await harness.app.start();
    (harness.app.phase as LedgerReady).ledger.dispose();

    await harness.app.disposeAndFlush();

    expect(harness.stores.single.isDisposed, isTrue);
    expect(harness.logger.errors.single.message, 'AppBoot teardown failed');
  });

  test('a failed boot disposes its store without waiting for Retry', () async {
    final harness = _Harness()
      ..configure = (store) => store.failOn = StoreCall.load;

    await harness.app.start();

    expect(harness.app.phase, isA<Failed>());
    expect(harness.stores.single.isDisposed, isTrue);
  });

  test('a store that arrives after dispose is disposed on arrival', () async {
    final harness = _Harness()..createGate = Completer<void>();
    final boot = harness.app.start();
    await pumpEventQueue();

    harness.app.dispose();
    harness.createGate!.complete();
    await boot;

    expect(harness.stores.single.isDisposed, isTrue);
    expect(harness.stores.single.calls, isEmpty);
  });

  test('disposing during a load stops the boot at once', () async {
    final gate = Completer<void>();
    final harness = _Harness()..configure = (store) => store.loadGate = gate;
    final boot = harness.app.start();
    await pumpEventQueue();

    harness.app.dispose();
    expect(harness.stores.single.isDisposed, isTrue);
    gate.complete();
    await boot;

    expect(harness.app.phase, isA<Loading>());
    expect(
      harness.logger.errors.single.message,
      'AppBoot superseded boot failed',
    );
  });

  test('a disposed app ignores start, retry and lifecycle changes', () async {
    final harness = _Harness();
    await harness.app.start();
    await harness.app.disposeAndFlush();
    final flushes = harness.stores.single.flushCompletions;

    await harness.app.start();
    await harness.app.retry();
    harness.app.handleLifecycle(AppLifecycleState.paused);
    await pumpEventQueue();

    expect(harness.stores, hasLength(1));
    expect(harness.retries, 0);
    expect(harness.stores.single.flushCompletions, flushes);
  });

  test('retry reopens nothing until the old runtime is flushed', () async {
    final harness = _Harness();
    await harness.app.start();
    final old = harness.stores.single..armGate();

    final retry = harness.app.retry();
    await pumpEventQueue();
    expect(harness.app.phase, isA<Loading>());
    expect(harness.retries, 0);

    old.openGate();
    await retry;

    expect(harness.retries, 1);
    expect(old.isDisposed, isTrue);
    expect(harness.app.phase, isA<Ready>());
  });

  test('a store being released no longer reaches the save banner', () async {
    final harness = _Harness();
    await harness.app.start();
    final store = harness.stores.single;
    final report = store.errorHandler!;
    store.armGate();

    harness.app.dispose();
    report(SaveBannerState.failedWillRetry);

    expect(harness.reports, [SaveBannerState.clear]);
  });

  test('a failing retry preparation lands in failed', () async {
    final harness = _Harness()
      ..prepareRetry = () => throw StateError('invalidate failed');
    await harness.app.start();

    await harness.app.retry();

    expect(harness.app.phase, isA<Failed>());
  });
}
