import 'dart:math' as math;

import 'package:decimal/decimal.dart';
import 'package:spendwise/ledger/analysis/summaries/day_of_week_pattern.dart';
import 'package:spendwise/ui/common/charts/month_bars.dart';
import 'package:spendwise/ui/format/date_format.dart';
import 'package:spendwise/ui/format/money_format.dart';
import 'package:spendwise/ui/stats/trends/trends_tiles.dart';

// MARK: - Constants
const String _emptyMessage = 'No spending recorded in this period.';
const String _qualifier =
    'Average spending per weekday over the days with records.';
const String _asideSeparator = ' - ';
const String _isHighest = 'is highest';
const String _averagePer = 'Average per';
const String _average = 'average';
const String _noRecords = 'no records';
const String _wordSeparator = ' ';
const List<String> _weekdayNames = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];
const List<String> _weekdayInitials = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
const Duration _oneDay = Duration(days: 1);
const double _minBarValue = 0;

// MARK: - Mapping
TrendsDayOfWeek mapDayOfWeekPattern(DayOfWeekPattern read) {
  final aside = _aside(read);
  final highest = read.highestWeekday;
  if (highest == null) return _empty(aside);
  final index = _weekdayIndex(highest);
  final average = read.weekdays[index].average;
  if (average == null) return _empty(aside);
  return TrendsDayOfWeek(
    aside: aside,
    peak: _peak(index, average),
    bars: [for (final day in read.weekdays) _bar(day)],
    selectedIndex: index,
    qualifier: _qualifier,
  );
}

int _weekdayIndex(int weekday) => weekday - DateTime.monday;

String _aside(DayOfWeekPattern read) {
  final first = formatMonthLabel(read.window.start);
  final last = formatMonthLabel(read.window.end.subtract(_oneDay));
  return '$first$_asideSeparator$last';
}

TrendsDayOfWeek _empty(String aside) {
  return TrendsDayOfWeek(
    aside: aside,
    peak: null,
    bars: const [],
    selectedIndex: null,
    qualifier: _qualifier,
    emptyMessage: _emptyMessage,
  );
}

TrendsDayOfWeekPeak _peak(int index, Decimal average) {
  final name = _weekdayNames[index];
  return TrendsDayOfWeekPeak(
    title: '$name$_wordSeparator$_isHighest',
    sublabel: '$_averagePer$_wordSeparator$name',
    amount: _amount(average),
    amountKind: AmountKind.expense,
  );
}

TrendsWeekdayBar _bar(WeekdayAverage day) {
  final index = _weekdayIndex(day.weekday);
  final name = _weekdayNames[index];
  final average = day.average;
  if (average == null) {
    return TrendsWeekdayBar(
      label: _weekdayInitials[index],
      semanticLabel: '$name$_wordSeparator$_noRecords',
      value: _minBarValue,
      status: MonthBarStatus.blank,
    );
  }
  return TrendsWeekdayBar(
    label: _weekdayInitials[index],
    semanticLabel:
        '$name$_wordSeparator$_average$_wordSeparator${_amount(average)}',
    value: math.max(average.toDouble(), _minBarValue),
    status: MonthBarStatus.value,
  );
}

String _amount(Decimal average) => formatSignedMoney(-average);
