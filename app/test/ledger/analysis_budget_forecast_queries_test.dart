import 'package:analysis/analysis_query_result.dart';
import 'package:analysis/budgets/budget_forecast.dart';
import 'package:analysis/queries/budget_forecasts_query.dart';
import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:test_support/test_support.dart';

import 'analysis_pace_fixture.dart';
import 'analysis_test_support.dart';

Decimal _d(String value) => Decimal.parse(value);

Future<void> _loadFixtureWithBudgets(Ledger ledger, ManualRunner runner) async {
  addPaceHistoryToLedger(ledger);
  ledger.commands.addBudget(paceCategoryIDs[paceDining], paceDiningLimit);
  ledger.commands.addBudget(paceCategoryIDs[paceGroceries], paceGroceriesLimit);
  ledger.commands.addBudget(paceCategoryIDs[paceTransport], paceTransportLimit);
  await settle(runner, ledger);
}

BudgetForecast _forecastFor(BudgetForecasts forecasts, String categoryKey) {
  return forecasts.categoryBudgets.firstWhere(
    (f) => f.categoryID == paceCategoryIDs[categoryKey],
  );
}

void main() {
  group('BudgetForecastsQuery', () {
    test('the seed at its pinned day has no forecasts yet', () async {
      final queries = await setupSeededAnalysis(today: paceToday);

      final result = queries.read(const BudgetForecastsQuery());

      expect(result.state, AnalysisQueryState.ready);
      expect(result.value?.hasBaseline, isFalse);
      expect(result.value?.completeMonthCount, 2);
      expect(result.value?.allSpending, isNull);
      expect(result.value?.categoryBudgets, isEmpty);
      expect(result.value?.overCount, 0);
    });

    test('a limit change recomputes once the cache catches up', () async {
      final setup = setupAnalysis(today: paceToday);
      await _loadFixtureWithBudgets(setup.ledger, setup.runner);
      final beforeResult = setup.queries.read(const BudgetForecastsQuery());
      final before = beforeResult.value!;
      final diningBudget = _forecastFor(before, paceDining).budgetID!;

      setup.ledger.commands.updateBudgetLimit(
        diningBudget,
        Decimal.fromInt(600),
      );
      await settle(setup.runner, setup.ledger);
      final afterResult = setup.queries.read(const BudgetForecastsQuery());
      final after = afterResult.value!;

      expect(afterResult, isNot(same(beforeResult)));
      expect(before.overCount, 3);
      expect(_forecastFor(after, paceDining).overBy, isNull);
      expect(after.allSpending!.limit, _d('1170'));
      expect(after.overCount, 1);
    });
  });
}
