import 'package:analysis/budgets/budget_overview.dart';
import 'package:analysis/entry_record.dart';
import 'package:analysis/queries/budgets_query.dart';
import 'package:analysis/queries/recent_query.dart';
import 'package:domain/domain.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/boot/analysis_providers.dart';
import 'package:spendwise/boot/ledger_providers.dart';
import 'package:spendwise/ledger/analysis_cache.dart';
import 'package:spendwise/ledger/analysis_queries.dart';
import 'package:spendwise/ledger/ledger.dart';

import 'fixed_analysis_queries.dart';
import 'ledger_overrides.dart';
import 'query_stubs.dart';

const _pastRetryDelay = Duration(milliseconds: 250);
const _queriesYear = 2026;
const _buildFailure = 'boom';
const _missingQueriesMessage = 'requires ready analysis queries';

class _FailureProbe {
  int failures = 0;

  Never fail() {
    failures += 1;
    throw Exception(_buildFailure);
  }
}

class _FailingLedger extends Ledger {
  new(this._probe);

  final _FailureProbe _probe;

  @override
  LedgerView get state => _probe.fail();

  @override
  List<TransactionCategory> categories(CategoryKind kind) => _probe.fail();
}

class _FailingQueries extends AnalysisQueries with QueryStubs {
  new(this._probe)
    : super(
        ledger: Ledger(),
        cache: AnalysisCache(runner: syncComputeRunner),
        today: DateTime.utc(_queriesYear),
      ) {
    stub<RecentQuery, List<EntryRecord>>((_, _) => _probe.fail());
    stub<BudgetsQuery, BudgetsOverview>((_, _) => _probe.fail());
  }

  final _FailureProbe _probe;

  @override
  void notifyListeners() {}
}

void testFailedBuildIsNotRetried(
  String name,
  ProviderListenable<AsyncValue<Object?>> provider,
) {
  test('$name view model does not retry a failed build', () {
    fakeAsync((async) {
      final probe = _FailureProbe();
      final container =
          ProviderContainer(
              overrides: [
                ledgerReadsProvider.overrideWithValue(_FailingLedger(probe)),
                analysisQueriesProvider.overrideWith(
                  () => FixedAnalysisQueries(_FailingQueries(probe)),
                ),
              ],
            )
            ..listen(provider, (previous, next) {}, onError: (_, _) {})
            ..read(provider);
      async.flushMicrotasks();
      final failuresBeforeRetryDelay = probe.failures;
      async.elapse(_pastRetryDelay);
      final state = container.read(provider);
      container.dispose();

      expect(failuresBeforeRetryDelay, greaterThan(0));
      expect(probe.failures, failuresBeforeRetryDelay);
      expect(state, isA<AsyncError<Object?>>());
      expect(state.isLoading, isFalse);
      expect('${state.error}', contains(_buildFailure));
    });
  });
}

void testMissingLedgerBuildIsNotRetried(
  String name,
  ProviderListenable<AsyncValue<DateTime>> provider,
) {
  test('$name view model does not retry a build without a ledger', () {
    fakeAsync((async) {
      var builds = 0;
      final container =
          ProviderContainer(
              overrides: [
                ledgerReadsProvider.overrideWith((ref) {
                  builds += 1;
                  return null;
                }),
              ],
            )
            ..listen(provider, (previous, next) {}, onError: (_, _) {})
            ..read(provider);
      async.flushMicrotasks();
      final buildsBeforeRetryDelay = builds;
      async.elapse(_pastRetryDelay);
      final state = container.read(provider);
      container.dispose();

      expect(buildsBeforeRetryDelay, greaterThan(0));
      expect(builds, buildsBeforeRetryDelay);
      expect(state, isA<AsyncError<DateTime>>());
      expect(state.isLoading, isFalse);
    });
  });
}

void testMissingQueriesFailDescriptively(
  String name,
  ProviderListenable<AsyncValue<Object?>> provider,
) {
  test('$name view model fails descriptively without analysis queries', () {
    final container = ProviderContainer(
      overrides: [
        ...ledgerOverrides(Ledger()),
        analysisQueriesProvider.overrideWith(() => FixedAnalysisQueries(null)),
      ],
    );
    addTearDown(container.dispose);
    container.listen(provider, (previous, next) {}, onError: (_, _) {});

    final state = container.read(provider);

    expect('${state.error}', contains(_missingQueriesMessage));
  });
}
