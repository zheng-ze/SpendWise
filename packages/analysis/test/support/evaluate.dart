import 'package:analysis/analysis_query.dart';
import 'package:analysis/insights/insight_rules.dart';
import 'package:analysis/read_models/classification.dart';
import 'package:domain/domain.dart';

final defaultToday = DateTime.utc(2027, 5, 15);

T evaluate<T>(
  AnalysisQuery<T> query,
  LedgerState state, {
  DateTime? today,
  InsightRules? rules,
}) {
  final day = startOfDayUtc(today ?? defaultToday);
  return switch (query) {
    LedgerQuery<T>() => query.evaluate(state),
    DatedLedgerQuery<T>() => query.evaluate(state, day),
    ItemsQuery<T>() => query.evaluate(
      ItemsInput(
        ledger: state,
        items: analysisItems(state),
        today: day,
        rules: rules ?? InsightRules.defaults,
      ),
    ),
  };
}
