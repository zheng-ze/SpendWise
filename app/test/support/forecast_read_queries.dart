import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:spendwise/boot/providers.dart';
import 'package:spendwise/ledger/analysis/analysis_query_result.dart';
import 'package:spendwise/ledger/analysis/budgets/budget_forecast.dart';
import 'package:spendwise/ledger/analysis/queries/budget_forecasts_query.dart';
import 'package:spendwise/ledger/analysis_queries.dart';

import 'query_stubs.dart';

typedef ForecastRead = AnalysisQueryResult<BudgetForecasts>;
typedef ForecastReadTransform = ForecastRead Function(ForecastRead real);

const forecastReadPending = ForecastRead(
  value: null,
  state: AnalysisQueryState.loading,
  sourceRevision: null,
);

ForecastRead forecastReadFailed(Object failure) => ForecastRead(
  value: null,
  state: AnalysisQueryState.failed,
  sourceRevision: null,
  failure: failure,
);

ForecastRead forecastReadStamped(ForecastRead real, int sourceRevision) =>
    ForecastRead(
      value: real.value,
      state: real.state,
      sourceRevision: sourceRevision,
    );

class ForecastReadQueries extends AnalysisQueries with QueryStubs {
  ForecastReadQueries({
    required super.ledger,
    required super.cache,
    required super.today,
    required this.transform,
  }) {
    stub<BudgetForecastsQuery, BudgetForecasts>((_, real) => transform(real()));
  }

  final ForecastReadTransform transform;
}

Override forecastReadOverride(ForecastReadTransform transform) {
  return analysisQueriesProvider.overrideWith((ref) {
    final session = ref.watch(ledgerSessionProvider);
    if (session == null) return null;
    final queries = ForecastReadQueries(
      ledger: session.ledger,
      cache: session.analysisCache,
      today: ref.read(todayProvider),
      transform: transform,
    );
    ref.listen(todayProvider, (_, today) => queries.setToday(today));
    return queries;
  });
}
