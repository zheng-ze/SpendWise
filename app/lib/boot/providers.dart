import 'dart:async';

import 'package:domain/domain.dart';
import 'package:drift/drift.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:spendwise/boot/app_boot.dart';
import 'package:spendwise/boot/app_phase.dart';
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
  ref.onDispose(() => database.close().catchError((_) {}));
  return database;
});

final storeProvider = Provider<LedgerStore>((ref) {
  return DriftLedgerStore(ref.watch(ledgerDatabaseProvider));
});

final saveStateProvider = NotifierProvider<SaveStateNotifier, SaveBannerState>(
  SaveStateNotifier.new,
);

final analysisComputeRunnerProvider = Provider<ComputeRunner>(
  (ref) => isolateComputeRunner,
);

final ledgerSessionProvider = Provider<LedgerSession?>((ref) {
  final ledger = ref.watch(ledgerProvider);
  if (ledger == null) return null;
  final cache = AnalysisCache(runner: ref.watch(analysisComputeRunnerProvider));
  ref.onDispose(cache.dispose);
  return LedgerSession(ledger: ledger, analysisCache: cache);
});

final analysisQueriesProvider = ChangeNotifierProvider<AnalysisQueries?>((ref) {
  final session = ref.watch(ledgerSessionProvider);
  if (session == null) return null;
  final queries = AnalysisQueries(
    ledger: session.ledger,
    cache: session.analysisCache,
    today: ref.read(todayProvider),
  );
  ref.listen(todayProvider, (_, today) => queries.setToday(today));
  return queries;
});

final appBootProvider = ChangeNotifierProvider<AppBoot>((ref) {
  final saveState = ref.read(saveStateProvider.notifier);

  final boot = AppBoot(
    createStore: () async => ref.read(storeProvider),
    seedChanges: () => seedChanges(today: ref.read(todayProvider)),
    now: () => startOfDayUtc(ref.read(clockProvider)()),
    onSaveState: saveState.receive,
    onRetry: () {
      ref.invalidate(storeProvider);
      ref.invalidate(ledgerDatabaseProvider);
      ref.invalidate(databaseConnectionProvider);
    },
  );

  WidgetsBinding.instance.addObserver(boot);
  ref.onDispose(() => WidgetsBinding.instance.removeObserver(boot));

  unawaited(boot.start());
  return boot;
});

final appPhaseProvider = Provider<AppPhase>((ref) {
  return ref.watch(appBootProvider).phase;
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
    throw StateError('Ledger commands require a ready ledger.');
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
