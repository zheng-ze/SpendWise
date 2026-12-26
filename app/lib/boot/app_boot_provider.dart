import 'dart:ui' show AppLifecycleState;

import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/boot/app_boot.dart';
import 'package:spendwise/boot/app_phase.dart';
import 'package:spendwise/boot/boot_controls.dart';
import 'package:spendwise/boot/clock_providers.dart';
import 'package:spendwise/boot/persistence_providers.dart';
import 'package:spendwise/boot/save_state.dart';
import 'package:spendwise/boot/seed_data.dart';
import 'package:spendwise/persistence/store/persistence_processor.dart';

class AppBootNotifier extends Notifier<AppPhase> implements BootControls {
  AppBoot? _boot;

  @override
  AppPhase build() {
    final saveState = ref.read(saveStateProvider.notifier);
    final boot = _boot = AppBoot(
      createStore: () async => await ref.read(storeProvider),
      seedChanges: () => seedChanges(today: ref.read(todayProvider)),
      now: () => startOfDayUtc(ref.read(clockProvider)()),
      onSaveState: (banner) => saveState.value = banner,
      onRetry: () {
        ref
          ..invalidate(storeProvider)
          ..invalidate(ledgerDatabaseProvider)
          ..invalidate(databaseConnectionProvider);
      },
    );
    void publish() => state = boot.phase;
    boot.addListener(publish);
    ref.onDispose(() {
      boot
        ..removeListener(publish)
        ..dispose();
    });
    boot.launch();
    return boot.phase;
  }

  @override
  Future<void> retry() async {
    await _boot?.retry();
  }

  @override
  void handleLifecycle(AppLifecycleState state) =>
      _boot?.handleLifecycle(state);
}

final appBootProvider = NotifierProvider<AppBootNotifier, AppPhase>(
  AppBootNotifier.new,
);

final persistenceProcessorProvider = Provider<PersistenceProcessor?>((ref) {
  final phase = ref.watch(appBootProvider);
  return phase is LedgerReady ? phase.persistence : null;
});
