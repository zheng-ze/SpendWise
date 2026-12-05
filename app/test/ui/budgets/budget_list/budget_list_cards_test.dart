import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ledger/analysis/budgets/budget_forecast.dart';
import 'package:spendwise/ledger/analysis/budgets/budget_overview.dart';
import 'package:spendwise/ui/budgets/budget_list/budget_list_cards.dart';
import 'package:spendwise/ui/format/money_format.dart';

CategoryBudgetRow _row(String id, BudgetAllowance? allowance) =>
    CategoryBudgetRow(
      budgetID: id,
      categoryID: 'category-$id',
      name: 'Food',
      parentName: null,
      limit: Decimal.fromInt(100),
      spend: Decimal.fromInt(40),
      allowance: allowance,
    );

BudgetForecast _forecast(
  String id, {
  String limit = '100',
  String projected = '60',
  String? overBy,
}) => BudgetForecast(
  budgetID: id,
  categoryID: 'category-$id',
  limit: Decimal.parse(limit),
  spentSoFar: Decimal.fromInt(40),
  monthlyAverage: Decimal.fromInt(60),
  projected: Decimal.parse(projected),
  overBy: overBy == null ? null : Decimal.parse(overBy),
);

BudgetForecasts _forecasts(List<BudgetForecast> list) => BudgetForecasts(
  month: DateTime.utc(2026, 12),
  completeMonthCount: 3,
  allSpending: null,
  categoryBudgets: list,
);

void main() {
  group('budgetAllowanceNote', () {
    test('a daily allowance reads with two decimals and is not over', () {
      final perDay = Decimal.parse('32.4');

      final note = budgetAllowanceNote(DailyAllowance(perDay));

      expect(note?.text, 'S\$32.40 a day to stay within budget');
      expect(note?.over, isFalse);
    });

    test('over budget reads Over budget and is over', () {
      final note = budgetAllowanceNote(const OverBudget());

      expect(note?.text, 'Over budget');
      expect(note?.over, isTrue);
    });

    test('no allowance gives no note', () {
      expect(budgetAllowanceNote(null), isNull);
    });
  });

  test('budgetListCards carries each row allowance note', () {
    final cards = budgetListCards(
      [
        _row('a', DailyAllowance(Decimal.parse('32.4'))),
        _row('b', const OverBudget()),
        _row('c', null),
      ],
      LedgerState(),
      forecasts: null,
      copy: BudgetForecastCopy.budgets,
    );

    expect(cards[0].allowance?.over, isFalse);
    expect(cards[0].allowance?.text, 'S\$32.40 a day to stay within budget');
    expect(cards[1].allowance, (text: 'Over budget', over: true));
    expect(cards[2].allowance, isNull);
  });

  group('budgetRowForecast', () {
    test('a forecast that is not over reads On pace in both copies', () {
      final forecast = _forecast('a');

      for (final copy in BudgetForecastCopy.values) {
        final row = budgetRowForecast(forecast, copy);

        expect(row?.chip, 'On pace');
        expect(row?.chipOver, isFalse);
      }
    });

    test('an over forecast on the budgets list says at this pace', () {
      final forecast = _forecast('a', projected: '130', overBy: '30');

      final row = budgetRowForecast(forecast, BudgetForecastCopy.budgets);

      expect(
        row?.chip,
        'Over by ${formatMoney(Decimal.fromInt(30))} at this pace',
      );
      expect(row?.chipOver, isTrue);
    });

    test('an over forecast in budget watch omits at this pace', () {
      final forecast = _forecast('a', projected: '130', overBy: '30');

      final row = budgetRowForecast(forecast, BudgetForecastCopy.budgetWatch);

      expect(row?.chip, 'Over by ${formatMoney(Decimal.fromInt(30))}');
      expect(row?.chip, isNot(contains('at this pace')));
    });

    test('a non-over line sits at projected over limit', () {
      final row = budgetRowForecast(
        _forecast('a', projected: '60'),
        BudgetForecastCopy.budgets,
      );

      expect(row?.line, (position: 0.6, over: false));
    });

    test('an over line sits at the track end and is over', () {
      final row = budgetRowForecast(
        _forecast('a', projected: '130', overBy: '30'),
        BudgetForecastCopy.budgets,
      );

      expect(row?.line, (position: 1.0, over: true));
    });

    test('no forecast gives no row forecast', () {
      expect(budgetRowForecast(null, BudgetForecastCopy.budgets), isNull);
    });
  });

  test('budgetListCards matches forecasts to rows by budget id', () {
    final forecasts = _forecasts([
      _forecast('b', projected: '130', overBy: '30'),
    ]);

    final cards = budgetListCards(
      [_row('a', null), _row('b', null)],
      LedgerState(),
      forecasts: forecasts,
      copy: BudgetForecastCopy.budgetWatch,
    );

    expect(cards[0].forecast, isNull);
    expect(cards[1].forecast?.chipOver, isTrue);
  });

  test('budgetListCards without forecasts leaves every forecast null', () {
    final cards = budgetListCards(
      [_row('a', null)],
      LedgerState(),
      forecasts: null,
      copy: BudgetForecastCopy.budgets,
    );

    expect(cards.single.forecast, isNull);
  });
}
