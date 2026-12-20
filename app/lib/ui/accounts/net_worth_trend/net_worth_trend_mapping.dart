import 'package:analysis/read_models/net_worth_series.dart';
import 'package:domain/domain.dart';
import 'package:equatable/equatable.dart';
import 'package:spendwise/ui/accounts/net_worth_trend/net_worth_trend_constants.dart';
import 'package:spendwise/ui/common/charts/line_chart_axis.dart';
import 'package:spendwise/ui/format/amount_style.dart';
import 'package:spendwise/ui/format/chart_value.dart';
import 'package:spendwise/ui/format/date_format.dart';
import 'package:spendwise/ui/format/money_format.dart';

class NetWorthTrendChart extends Equatable {
  NetWorthTrendChart({
    required List<double> values,
    required this.minY,
    required this.maxY,
    required List<String> monthLabels,
  }) : values = List.unmodifiable(values),
       monthLabels = List.unmodifiable(monthLabels);

  final List<double> values;
  final double minY;
  final double maxY;
  final List<String> monthLabels;

  @override
  List<Object?> get props => [values, minY, maxY, monthLabels];
}

class NetWorthTrendTileView extends Equatable {
  const NetWorthTrendTileView({
    required this.aside,
    required this.subLine,
    required this.headline,
    required this.headlineValue,
    required this.change,
    required this.changeKind,
    required this.chart,
    required this.note,
  });

  final String aside;
  final String subLine;
  final String headline;
  final Decimal headlineValue;
  final String change;
  final AmountKind changeKind;
  final NetWorthTrendChart chart;
  final String? note;

  @override
  List<Object?> get props => [
    aside,
    subLine,
    headline,
    headlineValue,
    change,
    changeKind,
    chart,
    note,
  ];
}

NetWorthTrendTileView? netWorthTrendTile({
  required NetWorthSeries? series,
  required DateTime today,
}) {
  if (series == null) return null;
  final points = series.points;
  final change = series.change;
  final first = points.firstOrNull;
  final last = points.lastOrNull;
  if (points.length < netWorthTrendMinimumPoints ||
      change == null ||
      first == null ||
      last == null) {
    return null;
  }
  final range =
      '${formatMonthLabel(first.month)} - ${formatMonthLabel(last.month)}';
  return NetWorthTrendTileView(
    aside: range,
    subLine: 'Now, ${formatDayMonthLong(today)}',
    headline: formatSignedMoney(last.value),
    headlineValue: last.value,
    change: _changeLine(change),
    changeKind: amountKindOfSign(change.amount),
    chart: _chart(points),
    note: series.excludesDatedAhead ? netWorthTrendDatedAheadNote : null,
  );
}

String _changeLine(NetWorthChange change) {
  final amount = formatSignedMoney(change.amount);
  final span = formatMonthCount(change.months);
  final head = '$amount over $span';
  final percent = change.percent;
  if (percent == null) return head;
  return '$head, ${formatSignedPercent(percent)}';
}

NetWorthTrendChart _chart(List<NetWorthPoint> points) {
  final values = [for (final point in points) chartValue(point.value)];
  final axis = lineChartAxis(values);
  return NetWorthTrendChart(
    values: values,
    minY: axis.minY,
    maxY: axis.maxY,
    monthLabels: [for (final point in points) formatMonthInitial(point.month)],
  );
}
