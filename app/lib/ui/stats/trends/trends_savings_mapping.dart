import 'package:analysis/insights/completeness.dart';
import 'package:analysis/summaries/savings_rate.dart';
import 'package:decimal/decimal.dart';
import 'package:spendwise/ui/common/charts/month_bars.dart';
import 'package:spendwise/ui/format/chart_value.dart';
import 'package:spendwise/ui/format/date_format.dart';
import 'package:spendwise/ui/format/money_format.dart';
import 'package:spendwise/ui/stats/trends/trends_tiles.dart';

// MARK: - Constants
const String _emptyMessage = 'No income recorded in this period.';
const String _averageTitle = 'Period average';
const String _oneCompleteMonth = '1 complete month';
const String _completeMonthsSuffix = 'complete months';
const String _unavailable = 'Unavailable';
const String _aside = 'Income minus spending';
const String _noRate = 'No rate';
const String _percentSuffix = '%';
const String _sentenceSeparator = ' ';
const String _listSeparator = ', ';
const String _listLastSeparator = ' and ';
const String _wordSeparator = ' ';
const String _defaultQualifier =
    'Complete months with income make up the average.';
const String _oneIncompleteVerb = 'is incomplete and stays out of the average.';
const String _manyIncompleteVerb =
    'are incomplete and stay out of the average.';
const String _oneNoRecordsVerb = 'has no records.';
const String _manyNoRecordsVerb = 'have no records.';
const String _oneNoIncomeVerb = 'has no income.';
const String _manyNoIncomeVerb = 'have no income.';

const int _rateScale = 1;
const int _selectedIndex = 11;
const double _minBarValue = 0;
const double savingsRateFullScale = 100;

// MARK: - Mapping
TrendsSavingsRate mapSavingsRate(SavingsRate read, {required DateTime today}) {
  final hasRate = read.months.any((month) => month.ratePercent != null);
  final statuses = [for (final month in read.months) _barStatus(month, today)];
  final bars = [
    for (var i = 0; i < read.months.length; i++)
      _bar(read.months[i], statuses[i]),
  ];
  return TrendsSavingsRate(
    averageTitle: _averageTitle,
    averageSublabel: _averageSublabel(read.averagedMonthCount),
    averageValue: _averageValue(read.averageRatePercent),
    averageKind: _averageKind(read.averageRatePercent),
    aside: _aside,
    bars: bars,
    selectedIndex: _selectedIndex,
    qualifier: _qualifier(read.months, statuses),
    emptyMessage: hasRate ? null : _emptyMessage,
  );
}

// MARK: - Headline
String _averageSublabel(int count) {
  if (count == 1) return _oneCompleteMonth;
  return '$count $_completeMonthsSuffix';
}

String _averageValue(Decimal? average) {
  if (average == null) return _unavailable;
  return _formatRate(average);
}

AmountKind _averageKind(Decimal? average) {
  if (average != null && average < Decimal.zero) return AmountKind.expense;
  return AmountKind.income;
}

String _formatRate(Decimal rate) {
  return '${formatFixedPercent(rate.round(scale: _rateScale), fractionDigits: _rateScale)}'
      '$_percentSuffix';
}

// MARK: - Bars
TrendsSavingsBar _bar(SavingsRateMonth month, MonthBarStatus status) {
  final rate = month.ratePercent;
  final rateText = rate == null ? _noRate : _formatRate(rate);
  return TrendsSavingsBar(
    label: formatMonthInitial(month.month),
    semanticLabel: '${formatMonthNameYear(month.month)} $rateText',
    value: _barValue(rate),
    status: status,
  );
}

double _barValue(Decimal? rate) {
  if (rate == null) return _minBarValue;
  return chartValue(rate).clamp(_minBarValue, savingsRateFullScale);
}

MonthBarStatus _barStatus(SavingsRateMonth month, DateTime today) {
  if (month.completeness == PeriodCompleteness.preRecord) {
    return MonthBarStatus.blank;
  }
  if (month.window.start.isAfter(today)) return MonthBarStatus.blank;
  final incomplete = month.completeness == PeriodCompleteness.incomplete;
  if (month.ratePercent == null) {
    return incomplete ? MonthBarStatus.blank : MonthBarStatus.gap;
  }
  return incomplete ? MonthBarStatus.incomplete : MonthBarStatus.value;
}

// MARK: - Qualifier
String _qualifier(
  List<SavingsRateMonth> months,
  List<MonthBarStatus> statuses,
) {
  final incomplete = <SavingsRateMonth>[];
  final noRecords = <SavingsRateMonth>[];
  final noIncome = <SavingsRateMonth>[];
  for (var i = 0; i < months.length; i++) {
    final month = months[i];
    if (statuses[i] == MonthBarStatus.incomplete) incomplete.add(month);
    if (statuses[i] != MonthBarStatus.gap) continue;
    final hasNoRecords =
        month.income == Decimal.zero && month.spending == Decimal.zero;
    (hasNoRecords ? noRecords : noIncome).add(month);
  }
  final sentences = [
    _incompleteSentence(incomplete),
    _monthsSentence(noRecords, _oneNoRecordsVerb, _manyNoRecordsVerb),
    _monthsSentence(noIncome, _oneNoIncomeVerb, _manyNoIncomeVerb),
  ].nonNulls;
  if (sentences.isEmpty) return _defaultQualifier;
  return sentences.join(_sentenceSeparator);
}

String? _incompleteSentence(List<SavingsRateMonth> months) {
  if (months.isEmpty) return null;
  final items = [for (final month in months) _monthRateLabel(month)];
  final verb = months.length == 1 ? _oneIncompleteVerb : _manyIncompleteVerb;
  return '${_joinList(items)}$_wordSeparator$verb';
}

String? _monthsSentence(
  List<SavingsRateMonth> months,
  String oneVerb,
  String manyVerb,
) {
  if (months.isEmpty) return null;
  final names = [for (final month in months) formatMonthName(month.month)];
  final verb = months.length == 1 ? oneVerb : manyVerb;
  return '${_joinList(names)}$_wordSeparator$verb';
}

String _joinList(List<String> items) {
  if (items.length == 1) return items.single;
  final head = items.sublist(0, items.length - 1).join(_listSeparator);
  return '$head$_listLastSeparator${items.last}';
}

String _monthRateLabel(SavingsRateMonth month) {
  final name = formatMonthName(month.month);
  final rate = _formatRate(month.ratePercent ?? Decimal.zero);
  return '$name$_wordSeparator$rate';
}
