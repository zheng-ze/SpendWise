import 'dart:async';

import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';

import 'package:spendwise/boot/app_logger.dart';
import 'package:spendwise/boot/app_phase.dart';
import 'package:spendwise/ledger/event_bus.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/persistence/store/ledger_store.dart';
import 'package:spendwise/persistence/store/persistence_processor.dart';

typedef StoreFactory = Future<LedgerStore> Function();

typedef SeedBuilder = List<LedgerChange> Function();

class AppBoot extends ChangeNotifier with WidgetsBindingObserver {
  AppBoot({
    required this.createStore,
    required this.seedChanges,
    this.onSaveState,
    this.onRetry,
    required this.now,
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

  EventBus? _bus;

  PersistenceProcessor? _persistence;

  Ledger? _ledger;

  bool _observing = false;

  void launch() {
    _observing = true;
    WidgetsBinding.instance.addObserver(this);
    unawaited(start());
  }

  Future<void> start() async {
    await _teardown();
    _setPhase(const Loading());

    try {
      final store = await createStore();
      await store.setErrorHandler(_handleSaveState);
      await store.seedIfFirstLaunch(seedChanges());

      final state = await store.load();

      final bus = _bus = EventBus();
      final persistence = _persistence = PersistenceProcessor(
        store: store,
        bus: bus,
      );
      await persistence.start();

      final ledger = _ledger = Ledger(state: state, bus: bus);

      _setPhase(Ready(ledger: ledger, persistence: persistence));

      ledger.commands.resolvePlans(now());
    } on Object catch (error, stackTrace) {
      logger.error(
        'AppBoot failed to load',
        error: error,
        stackTrace: stackTrace,
      );
      _setPhase(Failed(error, stackTrace));
    }
  }

  Future<void> retry() {
    onRetry?.call();
    return start();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final phase = _phase;
    if (phase is! Ready) return;

    switch (state) {
      case AppLifecycleState.resumed:
        phase.ledger.commands.resolvePlans(now());
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
        unawaited(_flushInBackground(phase.persistence));
      case AppLifecycleState.detached:
        break;
    }
  }

  Future<void> _teardown() async {
    final persistence = _persistence;
    if (persistence != null) {
      try {
        await persistence.flush();
      } on Object catch (error, stackTrace) {
        logger.error(
          'AppBoot teardown flush failed',
          error: error,
          stackTrace: stackTrace,
        );
      }
      await persistence.dispose();
    }
    _ledger?.dispose();
    _persistence = null;
    _ledger = null;

    await _bus?.dispose();
    _bus = null;
  }

  bool _disposed = false;

  Future<void> disposeAndFlush() async {
    if (_disposed) return;
    _disposed = true;
    _stopObserving();
    await _teardown();
    super.dispose();
  }

  @override
  void dispose() {
    if (_observing) WidgetsBinding.instance.removeObserver(this);
    _observing = false;
    if (_disposed) return;
    _disposed = true;
    unawaited(_teardownLogged());
    super.dispose();
  }

  Future<void> _flushInBackground(PersistenceProcessor persistence) async {
    try {
      await persistence.flush();
    } on Object catch (error, stackTrace) {
      logger.error(
        'AppBoot backgrounding flush failed',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  Future<void> _teardownLogged() async {
    try {
      await _teardown();
    } on Object catch (error, stackTrace) {
      logger.error(
        'AppBoot dispose teardown failed',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  void _stopObserving() {
    if (!_observing) return;
    _observing = false;
    WidgetsBinding.instance.removeObserver(this);
  }

  void _handleSaveState(SaveBannerState state) => onSaveState?.call(state);

  void _setPhase(AppPhase phase) {
    _phase = phase;
    notifyListeners();
  }
}
