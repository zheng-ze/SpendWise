import 'package:analysis/budgets/budget_forecast.dart';
import 'package:analysis/queries/budget_forecasts_query.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';
import 'package:test_support/test_support.dart';

import 'support/evaluate.dart';

LedgerState _fixtureWithBudgets() {
  final state = LedgerState();
  addPaceHistory(state);
  state
    ..addBudget(paceCategoryIDs[paceDining], paceDiningLimit)
    ..addBudget(paceCategoryIDs[paceGroceries], paceGroceriesLimit)
    ..addBudget(paceCategoryIDs[paceTransport], paceTransportLimit);
  return state;
}

BudgetForecasts _forecasts(LedgerState state) {
  return evaluate(const BudgetForecastsQuery(), state, today: paceToday);
}

BudgetForecast _forecastFor(BudgetForecasts forecasts, String categoryKey) {
  return forecasts.categoryBudgets.firstWhere(
    (f) => f.categoryID == paceCategoryIDs[categoryKey],
  );
}

void main() {
  group('BudgetForecastsQuery', () {
    test('the fixture through the ledger gives the AC2 forecasts', () {
      final forecasts = _forecasts(_fixtureWithBudgets());
      final cap = forecasts.allSpending!;

      expect(_forecastFor(forecasts, paceDining).overBy, dec('98.15'));
      expect(_forecastFor(forecasts, paceGroceries).overBy, isNull);
      expect(_forecastFor(forecasts, paceTransport).overBy, dec('11.07'));
      expect(cap.isDerivedCap, isTrue);
      expect(cap.limit, dec('920'));
      expect(cap.projected, dec('927.30'));
      expect(cap.overBy, dec('7.30'));
      expect(forecasts.overCount, 3);
    });

    test('a limit change gives new forecasts', () {
      final state = _fixtureWithBudgets();
      final before = _forecasts(state);
      final diningBudget = _forecastFor(before, paceDining).budgetID!;

      state.updateBudgetLimit(diningBudget, Decimal.fromInt(600));
      final after = _forecasts(state);

      expect(before.overCount, 3);
      expect(_forecastFor(after, paceDining).overBy, isNull);
      expect(after.allSpending!.limit, dec('1170'));
      expect(after.overCount, 1);
    });
  });
}
