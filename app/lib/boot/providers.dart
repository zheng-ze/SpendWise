import 'dart:async';
import 'dart:ui' show AppLifecycleState;

import 'package:domain/domain.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart' show protected, visibleForOverriding;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/boot/app_boot.dart';
import 'package:spendwise/boot/app_logger.dart';
import 'package:spendwise/boot/app_phase.dart';
import 'package:spendwise/boot/ledger_not_ready.dart';
import 'package:spendwise/boot/save_banner_state.dart';
import 'package:spendwise/boot/save_state.dart';
import 'package:spendwise/boot/seed_data.dart';
import 'package:spendwise/import/money_manager/money_manager_importer.dart';
import 'package:spendwise/ledger/analysis_cache.dart';
import 'package:spendwise/ledger/analysis_queries.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/ledger/ledger_commands.dart';
import 'package:spendwise/ledger/ledger_session.dart';
import 'package:spendwise/persistence/database/database_connection.dart';
import 'package:spendwise/persistence/database/ledger_database.dart';
import 'package:spendwise/persistence/store/drift_ledger_store.dart';
import 'package:spendwise/persistence/store/ledger_store.dart';
import 'package:spendwise/persistence/store/persistence_processor.dart';
import 'package:spendwise/settings/app_settings.dart';

final databaseConnectionProvider = Provider<Future<QueryExecutor>>((ref) {
  return openLedgerConnection();
});

final ledgerDatabaseProvider = Provider<LedgerDatabase>((ref) {
  final database = LedgerDatabase(
    LazyDatabase(() => ref.read(databaseConnectionProvider)),
  );
  final logger = ref.watch(appLoggerProvider);
  ref.onDispose(() => unawaited(_closeDatabase(database, logger)));
  return database;
});

Future<void> _closeDatabase(LedgerDatabase database, AppLogger logger) async {
  try {
    await database.close();
  } on Exception catch (error, stackTrace) {
    logger.error(
      'Ledger database close failed',
      error: error,
      stackTrace: stackTrace,
    );
  }
}

final storeProvider = Provider<LedgerStore>((ref) {
  return DriftLedgerStore(ref.watch(ledgerDatabaseProvider));
});

final saveStateProvider = NotifierProvider<SaveStateNotifier, SaveBannerState>(
  SaveStateNotifier.new,
);

final analysisComputeRunnerProvider = Provider<AnalysisRunner>(
  (ref) => isolateComputeRunner,
);

final ledgerSessionProvider = Provider<LedgerSession?>((ref) {
  final ledger = ref.watch(ledgerProvider);
  if (ledger == null) return null;
  final cache = AnalysisCache(
    runner: ref.watch(analysisComputeRunnerProvider),
    logger: ref.watch(appLoggerProvider),
  );
  ref.onDispose(cache.dispose);
  return LedgerSession(ledger: ledger, analysisCache: cache);
});

class AnalysisQueriesNotifier extends Notifier<AnalysisQueries?> {
  @override
  AnalysisQueries? build() {
    final session = ref.watch(ledgerSessionProvider);
    if (session == null) return null;
    AnalysisQueries? queries;
    ref.listen(todayProvider, (_, today) {
      queries = switch (queries) {
        final current? => current..setToday(today),
        null => adopt(createQueries(session, today)),
      };
    }, fireImmediately: true);
    return queries;
  }

  @protected
  AnalysisQueries adopt(AnalysisQueries queries) {
    void publish() => state = queries;
    queries.addListener(publish);
    ref.onDispose(() {
      queries
        ..removeListener(publish)
        ..dispose();
    });
    return queries;
  }

  @visibleForOverriding
  AnalysisQueries createQueries(LedgerSession session, DateTime today) {
    return AnalysisQueries(
      ledger: session.ledger,
      cache: session.analysisCache,
      today: today,
    );
  }

  @override
  bool updateShouldNotify(AnalysisQueries? previous, AnalysisQueries? next) {
    return true;
  }
}

final analysisQueriesProvider =
    NotifierProvider<AnalysisQueriesNotifier, AnalysisQueries?>(
      AnalysisQueriesNotifier.new,
    );

class AppBootNotifier extends Notifier<AppPhase> {
  AppBoot? _boot;

  @override
  AppPhase build() {
    final saveState = ref.read(saveStateProvider.notifier);
    final boot = _boot = AppBoot(
      createStore: () async => await ref.read(storeProvider),
      seedChanges: () => seedChanges(today: ref.read(todayProvider)),
      now: () => startOfDayUtc(ref.read(clockProvider)()),
      onSaveState: (banner) => saveState.banner = banner,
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

  Future<void> retry() async {
    await _boot?.retry();
  }

  void handleLifecycle(AppLifecycleState state) =>
      _boot?.handleLifecycle(state);
}

final appBootProvider = NotifierProvider<AppBootNotifier, AppPhase>(
  AppBootNotifier.new,
);

final appPhaseProvider = Provider<AppPhase>((ref) {
  return ref.watch(appBootProvider);
});

final ledgerProvider = Provider<Ledger?>((ref) {
  final phase = ref.watch(appPhaseProvider);
  return phase is Ready ? phase.ledger : null;
});

final persistenceProcessorProvider = Provider<PersistenceProcessor?>((ref) {
  final phase = ref.watch(appPhaseProvider);
  return phase is Ready ? phase.persistence : null;
});

final moneyManagerImporterProvider = Provider<MoneyManagerImporter?>((ref) {
  final ledger = ref.watch(ledgerProvider);
  final processor = ref.watch(persistenceProcessorProvider);
  if (ledger == null || processor == null) return null;
  return MoneyManagerImporter(ledger: ledger, flush: processor.flush);
});

final _ledgerCommandsProvider = Provider<LedgerCommands>((ref) {
  final ledger = ref.watch(ledgerProvider);
  if (ledger == null) {
    throw const LedgerNotReady('Ledger commands require a ready ledger.');
  }
  return ledger.commands;
});

final entryCommandsProvider = Provider<EntryCommands>(
  (ref) => ref.watch(_ledgerCommandsProvider),
);

final accountCommandsProvider = Provider<AccountCommands>(
  (ref) => ref.watch(_ledgerCommandsProvider),
);

final categoryCommandsProvider = Provider<CategoryCommands>(
  (ref) => ref.watch(_ledgerCommandsProvider),
);

final planCommandsProvider = Provider<PlanCommands>(
  (ref) => ref.watch(_ledgerCommandsProvider),
);

final budgetCommandsProvider = Provider<BudgetCommands>(
  (ref) => ref.watch(_ledgerCommandsProvider),
);

final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

final todayProvider = Provider<DateTime>((ref) {
  return startOfDayUtc(ref.watch(clockProvider)());
});

final appSettingsProvider = Provider<AppSettings>((ref) => const AppSettings());

final scanStripEnabledProvider = FutureProvider<bool>((ref) {
  return ref.watch(appSettingsProvider).scanStripEnabled();
});
