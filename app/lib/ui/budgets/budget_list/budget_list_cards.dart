import 'package:decimal/decimal.dart';
import 'package:domain/domain.dart';
import 'package:spendwise/ledger/analysis/budgets/budget_forecast.dart';
import 'package:spendwise/ledger/analysis/budgets/budget_overview.dart';
import 'package:spendwise/ui/format/money_format.dart';

typedef BudgetListCard = ({
  String id,
  String? savedHex,
  String name,
  String amounts,
  String status,
  BudgetTrackMarks marks,
  bool overLimit,
  BudgetAllowanceNote? allowance,
  BudgetRowForecast? forecast,
});

typedef BudgetAllowanceNote = ({String text, bool over});

const _allowanceSuffix = ' a day to stay within budget';
const _overBudgetText = 'Over budget';

BudgetAllowanceNote? budgetAllowanceNote(BudgetAllowance? allowance) =>
    switch (allowance) {
      DailyAllowance(:final perDay) => (
        text: '${formatMoney(perDay)}$_allowanceSuffix',
        over: false,
      ),
      OverBudget() => (text: _overBudgetText, over: true),
      null => null,
    };

enum BudgetForecastCopy { budgets, budgetWatch }

typedef BudgetRowForecast = ({String chip, bool chipOver});

const _onPaceText = 'On pace';
const _overByPrefix = 'Over by ';
const _atThisPaceSuffix = ' at this pace';
const _forecastDivisionScale = 12;

BudgetRowForecast? budgetRowForecast(
  BudgetForecast? forecast,
  BudgetForecastCopy copy,
) {
  if (forecast == null) return null;
  final overBy = forecast.overBy;
  if (overBy == null) {
    return (chip: _onPaceText, chipOver: false);
  }
  final suffix = switch (copy) {
    BudgetForecastCopy.budgets => _atThisPaceSuffix,
    BudgetForecastCopy.budgetWatch => '',
  };
  return (chip: '$_overByPrefix${formatMoney(overBy)}$suffix', chipOver: true);
}

typedef BudgetTrackMarks = ({
  double fill,
  double? limitLine,
  double? forecastLine,
});

BudgetTrackMarks budgetTrackMarks({
  required Decimal spend,
  required Decimal limit,
  required Decimal? projected,
}) {
  final projectedAmount = projected ?? Decimal.zero;
  final trackEnd = [
    limit,
    spend,
    projectedAmount,
  ].reduce((largest, value) => value > largest ? value : largest);
  final overLimit = trackEnd > limit;
  return (
    fill: _ratio(spend, trackEnd),
    limitLine: overLimit ? _ratio(limit, trackEnd) : null,
    forecastLine: projected == null ? null : _ratio(projected, trackEnd),
  );
}

double _ratio(Decimal part, Decimal whole) => (part / whole)
    .toDecimal(scaleOnInfinitePrecision: _forecastDivisionScale)
    .toDouble();

const _percentScale = 100;
const _percentDigits = 1;

List<BudgetListCard> budgetListCards(
  Iterable<CategoryBudgetRow> rows,
  LedgerState state, {
  required BudgetForecasts? forecasts,
  required BudgetForecastCopy copy,
}) => [
  for (final row in rows)
    _card(row, state, _forecastFor(forecasts, row.budgetID), copy),
];

BudgetListCard _card(
  CategoryBudgetRow row,
  LedgerState state,
  BudgetForecast? forecast,
  BudgetForecastCopy copy,
) {
  final percentUsed = row.utilizationRatio.toDouble() * _percentScale;
  return (
    id: row.budgetID,
    savedHex: state.categories[row.categoryID]?.colorHex,
    name: row.parentName == null ? row.name : '${row.parentName} / ${row.name}',
    amounts: '${formatMoney(row.spend)} of ${formatMoney(row.limit)}',
    status:
        '${formatMoney(row.remaining)} left / '
        '${percentUsed.toStringAsFixed(_percentDigits)}% used',
    overLimit: row.remaining < Decimal.zero,
    allowance: budgetAllowanceNote(row.allowance),
    marks: budgetTrackMarks(
      spend: row.spend,
      limit: row.limit,
      projected: forecast?.projected,
    ),
    forecast: budgetRowForecast(forecast, copy),
  );
}

BudgetForecast? _forecastFor(BudgetForecasts? forecasts, String budgetID) =>
    forecasts?.categoryBudgets
        .where((forecast) => forecast.budgetID == budgetID)
        .firstOrNull;
