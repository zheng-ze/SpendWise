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

BudgetTrackMarks _marks(String spend, String limit, [String? projected]) =>
    budgetTrackMarks(
      spend: Decimal.parse(spend),
      limit: Decimal.parse(limit),
      projected: projected == null ? null : Decimal.parse(projected),
    );

void main() {
  group('budgetTrackMarks', () {
    test('within the limit the fill and forecast line use the limit scale', () {
      final marks = _marks('40', '100', '60');

      expect(marks.fill, 0.4);
      expect(marks.forecastLine, 0.6);
      expect(marks.limitLine, isNull);
    });

    test('a projection over the limit rescales and draws the limit line', () {
      final marks = _marks('40', '100', '160');

      expect(marks.fill, 0.25);
      expect(marks.forecastLine, 1.0);
      expect(marks.limitLine, 0.625);
    });

    test('spend over the limit without a forecast still rescales', () {
      final marks = _marks('160', '100');

      expect(marks.fill, 1.0);
      expect(marks.forecastLine, isNull);
      expect(marks.limitLine, 0.625);
    });

    test('spend exactly at the limit draws no limit line', () {
      final marks = _marks('100', '100', '100');

      expect(marks.fill, 1.0);
      expect(marks.forecastLine, 1.0);
      expect(marks.limitLine, isNull);
    });

    test('spend over the limit with a lower forecast keeps both lines', () {
      final marks = _marks('150', '100', '120');

      expect(marks.fill, 1.0);
      expect(marks.forecastLine, 0.8);
      expect(marks.limitLine, closeTo(2 / 3, 1e-9));
    });
  });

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

  test('budgetListCards carries the track marks of each row', () {
    final cards = budgetListCards(
      [_row('a', null)],
      LedgerState(),
      forecasts: _forecasts([_forecast('a', projected: '160', overBy: '60')]),
      copy: BudgetForecastCopy.budgets,
    );

    expect(cards.single.marks.fill, 0.25);
    expect(cards.single.marks.limitLine, 0.625);
    expect(cards.single.marks.forecastLine, 1.0);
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
