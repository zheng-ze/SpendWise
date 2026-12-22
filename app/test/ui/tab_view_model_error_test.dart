import 'package:analysis/budgets/budget_overview.dart';
import 'package:analysis/entry_record.dart';
import 'package:analysis/queries/budgets_query.dart';
import 'package:analysis/queries/recent_query.dart';
import 'package:domain/domain.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/boot/providers.dart';
import 'package:spendwise/ledger/analysis_cache.dart';
import 'package:spendwise/ledger/analysis_queries.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/ledger/ledger_session.dart';
import 'package:spendwise/ui/accounts/accounts_view_model.dart';
import 'package:spendwise/ui/budgets/budget_list/budgets_list_view_model.dart';
import 'package:spendwise/ui/overview/overview_view_model.dart';
import 'package:spendwise/ui/plans/plan_list/plan_list_view_model.dart';
import 'package:spendwise/ui/settings/category/category_list_view_model.dart';
import 'package:spendwise/ui/settings/recycle_bin/recycle_bin_view_model.dart';
import 'package:spendwise/ui/transactions/transactions_view_model.dart';

import '../support/fixed_analysis_queries.dart';
import '../support/query_stubs.dart';

const _pastRetryDelay = Duration(milliseconds: 250);
const _queriesYear = 2026;
const _buildFailure = 'boom';
const _missingQueriesMessage = 'requires ready analysis queries';

final Map<String, ProviderListenable<AsyncValue<Object?>>>
_queryBackedProviders = {
  'Overview': overviewViewModelProvider,
  'Budgets list': budgetsListViewModelProvider,
};

final Map<String, ProviderListenable<AsyncValue<Object?>>> _tabProviders = {
  'Accounts': accountsViewModelProvider,
  'Category list': categoryListViewModelProvider,
  'Plan list': planListViewModelProvider,
  'Recycle bin': recycleBinViewModelProvider,
  'Budgets list': budgetsListViewModelProvider,
  'History': transactionsViewModelProvider(null),
};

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

LedgerSession _failingSession(_FailureProbe probe) => LedgerSession(
  ledger: _FailingLedger(probe),
  analysisCache: AnalysisCache(runner: syncComputeRunner),
);

void main() {
  for (final MapEntry(:key, :value) in _tabProviders.entries) {
    test('$key view model does not retry a failed build', () {
      fakeAsync((async) {
        final probe = _FailureProbe();
        final container =
            ProviderContainer(
                overrides: [
                  ledgerSessionProvider.overrideWithValue(
                    _failingSession(probe),
                  ),
                  analysisQueriesProvider.overrideWith(
                    () => FixedAnalysisQueries(_FailingQueries(probe)),
                  ),
                ],
              )
              ..listen(value, (previous, next) {}, onError: (_, _) {})
              ..read(value);
        async.flushMicrotasks();
        final failuresBeforeRetryDelay = probe.failures;
        async.elapse(_pastRetryDelay);
        final state = container.read(value);
        container.dispose();

        expect(failuresBeforeRetryDelay, greaterThan(0));
        expect(probe.failures, failuresBeforeRetryDelay);
        expect(state, isA<AsyncError<Object?>>());
        expect(state.isLoading, isFalse);
        expect('${state.error}', contains(_buildFailure));
      });
    });
  }

  test('Overview view model does not retry a build without a ledger', () {
    fakeAsync((async) {
      var builds = 0;
      final container =
          ProviderContainer(
              overrides: [
                ledgerSessionProvider.overrideWith((ref) {
                  builds += 1;
                  return null;
                }),
              ],
            )
            ..listen(
              overviewViewModelProvider,
              (previous, next) {},
              onError: (_, _) {},
            )
            ..read(overviewViewModelProvider);
      async.flushMicrotasks();
      final buildsBeforeRetryDelay = builds;
      async.elapse(_pastRetryDelay);
      final state = container.read(overviewViewModelProvider);
      container.dispose();

      expect(buildsBeforeRetryDelay, greaterThan(0));
      expect(builds, buildsBeforeRetryDelay);
      expect(state, isA<AsyncError<DateTime>>());
      expect(state.isLoading, isFalse);
    });
  });

  for (final MapEntry(:key, :value) in _queryBackedProviders.entries) {
    test('$key view model fails descriptively without analysis queries', () {
      final container = ProviderContainer(
        overrides: [
          ledgerProvider.overrideWithValue(Ledger()),
          analysisQueriesProvider.overrideWith(
            () => FixedAnalysisQueries(null),
          ),
        ],
      );
      addTearDown(container.dispose);
      container.listen(value, (previous, next) {}, onError: (_, _) {});

      final state = container.read(value);

      expect('${state.error}', contains(_missingQueriesMessage));
    });
  }
}
