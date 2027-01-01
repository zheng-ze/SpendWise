import 'dart:async';
import 'dart:ui';

import 'package:domain/domain.dart';
import 'package:flutter/foundation.dart';
import 'package:spendwise/boot/app_logger.dart';
import 'package:spendwise/boot/app_phase.dart';
import 'package:spendwise/boot/boot_attempt.dart';
import 'package:spendwise/boot/save_banner_state.dart';
import 'package:spendwise/ledger/event_bus.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/persistence/store/ledger_store.dart';
import 'package:spendwise/persistence/store/persistence_processor.dart';

typedef StoreFactory = Future<LedgerStore> Function();

typedef SeedBuilder = List<LedgerChange> Function();

class LedgerReady extends Ready {
  new({required this.ledger, required this.persistence});

  final Ledger ledger;

  final PersistenceProcessor persistence;
}

class AppBoot extends ChangeNotifier {
  new({
    required this.createStore,
    required this.seedChanges,
    required this.now,
    this.onSaveState,
    this.onRetry,
    this.logger = defaultAppLogger,
  });

  final AppLogger logger;

  final DateTime Function() now;

  final StoreFactory createStore;

  final SeedBuilder seedChanges;

  final SaveErrorHandler? onSaveState;

  final void Function()? onRetry;

  AppPhase _phase = const Loading();

  AppPhase get phase => _phase;

  BootAttempt? _attempt;

  Future<void> _releases = Future<void>.value();

  bool _disposed = false;

  void launch() => unawaited(start());

  Future<void> start() => _boot(prepare: () => _setPhase(const Loading()));

  Future<void> retry() async {
    if (_disposed) return;
    final booted = _boot(prepare: onRetry);
    _setPhase(const Loading());
    await booted;
  }

  Future<void> _boot({void Function()? prepare}) async {
    if (_disposed) return;
    final released = _releaseCurrent();
    final attempt = _attempt = BootAttempt(guardedFlush: _flushForTeardown);
    await released;
    if (attempt.isReleased) return;
    onSaveState?.call(SaveBannerState.clear);
    try {
      prepare?.call();
      await _wire(attempt);
    } on Object catch (error, stackTrace) {
      _fail(attempt, error, stackTrace);
    }
  }

  Future<void> _wire(BootAttempt attempt) async {
    if (attempt.isReleased) return;
    final store = await createStore();
    if (attempt.isReleased) return store.dispose();
    attempt.store = store;
    await store.setErrorHandler(_saveHandlerFor(attempt));
    if (attempt.isReleased) return;
    await store.seedIfFirstLaunch(seedChanges());
    if (attempt.isReleased) return;

    final state = await store.load();
    if (attempt.isReleased) return;

    final bus = attempt.bus = EventBus();
    final persistence = attempt.persistence = PersistenceProcessor(
      store: store,
      bus: bus,
    );
    await persistence.start();
    if (attempt.isReleased) return;

    final ledger = attempt.ledger = Ledger(state: state, bus: bus);
    _setPhase(LedgerReady(ledger: ledger, persistence: persistence));
    if (attempt.isReleased) return;

    ledger.commands.resolvePlans(now());
  }

  void _fail(BootAttempt attempt, Object error, StackTrace stackTrace) {
    final isSuperseded = attempt.isReleased;
    final message = isSuperseded
        ? 'AppBoot superseded boot failed'
        : 'AppBoot failed to load';
    logger.error(message, error: error, stackTrace: stackTrace);
    if (isSuperseded) return;

    unawaited(_releaseCurrent());
    _setPhase(Failed(error, stackTrace));
  }

  Future<void> _flushForTeardown(Future<void> Function() flush) =>
      _runLogged(flush, 'AppBoot teardown flush failed');

  Future<void> _releaseCurrent() {
    final attempt = _attempt;
    if (attempt == null || attempt.isReleased) return _releases;
    final release = _runLogged(attempt.release, 'AppBoot teardown failed');
    return _releases = Future.wait([_releases, release]);
  }

  void handleLifecycle(AppLifecycleState state) {
    final phase = _phase;
    if (_disposed || phase is! LedgerReady) return;

    switch (state) {
      case AppLifecycleState.resumed:
        phase.ledger.commands.resolvePlans(now());
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
        unawaited(
          _runLogged(
            phase.persistence.flush,
            'AppBoot backgrounding flush failed',
          ),
        );
      case AppLifecycleState.detached:
        break;
    }
  }

  Future<void> disposeAndFlush() async {
    if (_disposed) return;
    _disposed = true;
    await _releaseCurrent();
    super.dispose();
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    unawaited(_releaseCurrent());
    super.dispose();
  }

  Future<void> _runLogged(
    Future<void> Function() action,
    String failureMessage,
  ) async {
    try {
      await action();
    } on Object catch (error, stackTrace) {
      logger.error(failureMessage, error: error, stackTrace: stackTrace);
    }
  }

  SaveErrorHandler _saveHandlerFor(BootAttempt attempt) => (state) {
    if (!attempt.isReleased) onSaveState?.call(state);
  };

  void _setPhase(AppPhase phase) {
    _phase = phase;
    notifyListeners();
  }
}
