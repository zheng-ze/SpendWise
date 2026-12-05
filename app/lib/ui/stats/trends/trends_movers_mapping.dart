import 'package:domain/domain.dart';

import 'package:spendwise/ledger/analysis/insights/insight_rules.dart';
import 'package:spendwise/ledger/analysis/insights/matched_day_insights.dart';
import 'package:spendwise/ui/format/analysis_bucket_name.dart';
import 'package:spendwise/ui/format/date_format.dart';
import 'package:spendwise/ui/format/money_format.dart';
import 'package:spendwise/ui/stats/trends/trends_breakdown.dart';
import 'package:spendwise/ui/stats/trends/trends_tiles.dart';

const _historyNeededMessage =
    'More daily history needed to compare the same days in earlier months.';
const _noChangesMessage = 'No category stands out from your usual start yet.';
const _qualifierPrefix =
    'Same baseline as the Overview Insights: the same days in ';
const _qualifierSuffix = '.';
const _monthSeparator = ', ';
const _lastMonthJoiner = ' and ';
const _captionSoFar = ' so far against ';
const _captionUsualFor = ' usual for ';
const _percentSuffix = '%';
const _plusSign = '+';
const _percentFractionDigits = 1;
const _singleDayCount = 1;
const _lastMonthOffset = 1;

TrendsCategoryMovers mapCategoryMovers(
  MatchedDayInsights insights, {
  required Map<String, TrendsCategory> categories,
}) {
  if (insights.state == InsightState.historyNeeded) {
    return TrendsCategoryMovers(
      aside: null,
      rows: [],
      qualifier: null,
      emptyMessage: _historyNeededMessage,
    );
  }
  final range = _observedRange(insights);
  final rows = [
    for (final change in insights.changes)
      _moverRow(change, categories: categories, range: range),
  ];
  return TrendsCategoryMovers(
    aside: range,
    rows: rows,
    qualifier: _qualifier(insights.baselineWindows),
    emptyMessage: rows.isEmpty ? _noChangesMessage : null,
  );
}

String _observedRange(MatchedDayInsights insights) {
  final window = insights.observedWindow;
  if (insights.elapsedDayCount == _singleDayCount) {
    return formatDayMonthLong(window.start);
  }
  return formatWeekRange(window);
}

TrendsMoverRow _moverRow(
  CategoryChange change, {
  required Map<String, TrendsCategory> categories,
  required String range,
}) {
  final bucketID = change.bucketID;
  final name = categories[bucketID]?.name ?? analysisBucketName(bucketID);
  final higher = change.difference > Decimal.zero;
  final observed = formatMoney(change.observedTotal);
  final usual = formatMoney(change.usualMean);
  return TrendsMoverRow(
    name: name,
    direction: higher ? TrendsMoverDirection.up : TrendsMoverDirection.down,
    caption: '$observed$_captionSoFar$usual$_captionUsualFor$range',
    amount: formatSignedMoney(change.difference),
    percent: _signedPercent(change.relativeChangePercent),
    amountKind: higher ? AmountKind.expense : AmountKind.income,
  );
}

String? _signedPercent(Decimal? percent) {
  if (percent == null) return null;
  final sign = percent > Decimal.zero ? _plusSign : '';
  final body = percent.toStringAsFixed(_percentFractionDigits);
  return '$sign$body$_percentSuffix';
}

String _qualifier(List<DateRange> baselineWindows) {
  final months = [
    for (final window in baselineWindows) formatMonthName(window.start),
  ];
  return '$_qualifierPrefix${_joinMonths(months)}$_qualifierSuffix';
}

String _joinMonths(List<String> months) {
  if (months.length <= _lastMonthOffset) return months.join();
  final leading = months.sublist(0, months.length - _lastMonthOffset);
  final last = months.last;
  return '${leading.join(_monthSeparator)}$_lastMonthJoiner$last';
}
