import 'package:domain/domain.dart';
import 'package:flutter/foundation.dart';

import 'package:spendwise/ui/accounts/net_worth_trend/net_worth_trend_constants.dart';
import 'package:spendwise/ui/common/charts/line_chart_axis.dart';
import 'package:spendwise/ui/format/amount_style.dart';
import 'package:spendwise/ui/format/date_format.dart';
import 'package:spendwise/ui/format/money_format.dart';

// MARK: - NetWorthTrendChart
@immutable
class NetWorthTrendChart {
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
  bool operator ==(Object other) {
    return other is NetWorthTrendChart &&
        listEquals(other.values, values) &&
        other.minY == minY &&
        other.maxY == maxY &&
        listEquals(other.monthLabels, monthLabels);
  }

  @override
  int get hashCode => Object.hash(
    Object.hashAll(values),
    minY,
    maxY,
    Object.hashAll(monthLabels),
  );
}

// MARK: - NetWorthTrendTileView
@immutable
class NetWorthTrendTileView {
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
  bool operator ==(Object other) {
    return other is NetWorthTrendTileView &&
        other.aside == aside &&
        other.subLine == subLine &&
        other.headline == headline &&
        other.headlineValue == headlineValue &&
        other.change == change &&
        other.changeKind == changeKind &&
        other.chart == chart &&
        other.note == note;
  }

  @override
  int get hashCode => Object.hash(
    aside,
    subLine,
    headline,
    headlineValue,
    change,
    changeKind,
    chart,
    note,
  );
}

// MARK: - Mapping
NetWorthTrendTileView? netWorthTrendTile({
  required NetWorthSeries? series,
  required DateTime today,
}) {
  if (series == null) return null;
  final points = series.points;
  final change = series.change;
  if (points.length < netWorthTrendMinimumPoints || change == null) {
    return null;
  }
  final range =
      '${formatMonthLabel(points.first.month)}$netWorthTrendRangeSeparator'
      '${formatMonthLabel(points.last.month)}';
  return NetWorthTrendTileView(
    aside: range,
    subLine: '$netWorthTrendNowPrefix${formatDayMonthLong(today)}',
    headline: formatSignedMoney(points.last.value),
    headlineValue: points.last.value,
    change: _changeLine(change),
    changeKind: amountKindOfSign(change.amount),
    chart: _chart(points),
    note: series.excludesDatedAhead ? netWorthTrendDatedAheadNote : null,
  );
}

String _changeLine(NetWorthChange change) {
  final amount = formatSignedMoney(change.amount);
  final span = formatMonthCount(change.months);
  final head = '$amount$netWorthTrendChangeMiddle$span';
  final percent = change.percent;
  if (percent == null) return head;
  return '$head$netWorthTrendPercentSeparator${formatSignedPercent(percent)}';
}

NetWorthTrendChart _chart(List<NetWorthPoint> points) {
  final values = [for (final point in points) point.value.toDouble()];
  final axis = lineChartAxis(values);
  return NetWorthTrendChart(
    values: values,
    minY: axis.minY,
    maxY: axis.maxY,
    monthLabels: [for (final point in points) formatMonthInitial(point.month)],
  );
}
