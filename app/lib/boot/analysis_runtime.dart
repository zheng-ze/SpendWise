import 'package:flutter/foundation.dart' show protected, visibleForOverriding;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:spendwise/boot/analysis_providers.dart';
import 'package:spendwise/boot/app_logger.dart';
import 'package:spendwise/boot/clock_providers.dart';
import 'package:spendwise/boot/ledger_runtime.dart';
import 'package:spendwise/ledger/analysis_cache.dart';
import 'package:spendwise/ledger/analysis_queries.dart';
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

class AnalysisQueriesNotifier extends AnalysisReadsNotifier {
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
}

List<Override> analysisBindings({
  AnalysisReadsNotifier Function() notifier = AnalysisQueriesNotifier.new,
}) => [analysisQueriesProvider.overrideWith(notifier)];
