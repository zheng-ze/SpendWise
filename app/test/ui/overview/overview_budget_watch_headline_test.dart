import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ledger/analysis/budgets/budget_forecast.dart';
import 'package:spendwise/ledger/analysis/insights/usual_baseline.dart';
import 'package:spendwise/ui/overview/overview_budget_watch_headline.dart';
import 'package:spendwise/ui/overview/overview_constants.dart';

final _month = DateTime.utc(2026, 12);

BudgetForecast _forecast({required bool over}) {
  return BudgetForecast(
    budgetID: 'b',
    categoryID: 'c',
    limit: Decimal.fromInt(100),
    spentSoFar: Decimal.fromInt(50),
    monthlyAverage: Decimal.fromInt(100),
    projected: Decimal.fromInt(over ? 120 : 90),
    overBy: over ? Decimal.fromInt(20) : null,
  );
}

BudgetForecasts _forecasts({
  int overCount = 0,
  int completeMonthCount = usualMinimumCompleteMonths,
}) {
  return BudgetForecasts(
    month: _month,
    completeMonthCount: completeMonthCount,
    allSpending: null,
    categoryBudgets: [
      for (var i = 0; i < overCount; i++) _forecast(over: true),
      _forecast(over: false),
    ],
  );
}

void main() {
  test('is null without a baseline', () {
    final forecasts = _forecasts(
      overCount: 2,
      completeMonthCount: usualMinimumCompleteMonths - 1,
    );

    expect(budgetWatchHeadline(forecasts), isNull);
  });

  test('reads singular for one budget', () {
    expect(
      budgetWatchHeadline(_forecasts(overCount: 1)),
      '1 budget on course to go over this month.',
    );
  });

  test('reads plural for two budgets', () {
    expect(
      budgetWatchHeadline(_forecasts(overCount: 2)),
      '2 budgets on course to go over this month.',
    );
  });

  test('reads plural for three budgets', () {
    expect(
      budgetWatchHeadline(_forecasts(overCount: 3)),
      '3 budgets on course to go over this month.',
    );
  });

  test('reads none when no budget is over', () {
    expect(budgetWatchHeadline(_forecasts()), overviewBudgetWatchHeadlineNone);
  });
}
