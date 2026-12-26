import 'package:domain/domain.dart';
import 'package:flutter/foundation.dart' show protected, visibleForOverriding;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/boot/app_boot.dart';
import 'package:spendwise/boot/app_boot_provider.dart';
import 'package:spendwise/boot/app_logger.dart';
import 'package:spendwise/boot/clock_providers.dart';
import 'package:spendwise/boot/ledger_not_ready.dart';
import 'package:spendwise/ledger/analysis_cache.dart';
import 'package:spendwise/ledger/analysis_queries.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/ledger/ledger_commands.dart';
import 'package:spendwise/ledger/ledger_session.dart';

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

final ledgerProvider = Provider<Ledger?>((ref) {
  final phase = ref.watch(appBootProvider);
  return phase is LedgerReady ? phase.ledger : null;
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
