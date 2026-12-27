import 'package:analysis/budgets/budget_forecast.dart';
import 'package:analysis/budgets/budget_overview.dart';
import 'package:domain/domain.dart';
import 'package:spendwise/ui/format/chart_value.dart';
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
  ].fold(limit, (largest, value) => value > largest ? value : largest);
  final overLimit = trackEnd > limit;
  return (
    fill: chartRatio(spend, trackEnd),
    limitLine: overLimit ? chartRatio(limit, trackEnd) : null,
    forecastLine: projected == null ? null : chartRatio(projected, trackEnd),
  );
}

final _percentScale = Decimal.fromInt(100);
const _percentDigits = 1;

List<BudgetListCard> budgetListCards(
  Iterable<CategoryBudgetRow> rows,
  LedgerView state, {
  required BudgetForecasts? forecasts,
  required BudgetForecastCopy copy,
}) => [
  for (final row in rows)
    _card(row, state, _forecastFor(forecasts, row.budgetID), copy),
];

BudgetListCard _card(
  CategoryBudgetRow row,
  LedgerView state,
  BudgetForecast? forecast,
  BudgetForecastCopy copy,
) {
  final percentUsed = row.utilizationRatio * _percentScale;
  final parentName = row.parentName;
  return (
    id: row.budgetID,
    savedHex: state.categories[row.categoryID]?.colorHex,
    name: parentName == null ? row.name : '$parentName / ${row.name}',
    amounts: '${formatMoney(row.spend)} of ${formatMoney(row.limit)}',
    status:
        '${formatMoney(row.remaining)} left / '
        '${formatFixedPercent(percentUsed, fractionDigits: _percentDigits)}% used',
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
