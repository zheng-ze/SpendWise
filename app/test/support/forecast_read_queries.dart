import 'package:analysis/analysis_query_result.dart';
import 'package:analysis/budgets/budget_forecast.dart';
import 'package:analysis/queries/budget_forecasts_query.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:spendwise/boot/providers.dart';
import 'package:spendwise/ledger/analysis_queries.dart';
import 'package:spendwise/ledger/ledger_session.dart';

import 'query_stubs.dart';

typedef ForecastRead = AnalysisQueryResult<BudgetForecasts>;
typedef ForecastReadTransform = ForecastRead Function(ForecastRead real);

const AnalysisQueryResult<BudgetForecasts> forecastReadPending = ForecastRead(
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
  new({
    required super.ledger,
    required super.cache,
    required super.today,
    required this.transform,
  }) {
    stub<BudgetForecastsQuery, BudgetForecasts>((_, real) => transform(real()));
  }

  final ForecastReadTransform transform;
}

class _ForecastReadNotifier extends AnalysisQueriesNotifier {
  new(this.transform);

  final ForecastReadTransform transform;

  @override
  AnalysisQueries createQueries(LedgerSession session, DateTime today) {
    return ForecastReadQueries(
      ledger: session.ledger,
      cache: session.analysisCache,
      today: today,
      transform: transform,
    );
  }
}

Override forecastReadOverride(ForecastReadTransform transform) {
  return analysisQueriesProvider.overrideWith(
    () => _ForecastReadNotifier(transform),
  );
}
