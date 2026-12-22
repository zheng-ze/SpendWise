import 'package:analysis/summaries/day_of_week_pattern.dart';
import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ui/common/charts/month_bars.dart';
import 'package:spendwise/ui/format/chart_value.dart';
import 'package:spendwise/ui/format/money_format.dart';
import 'package:spendwise/ui/stats/trends/trends_day_of_week_mapping.dart';

const String _qualifier =
    'Average spending per weekday over the days with records.';
const String _emptyMessage = 'No spending recorded in this period.';
const String _expectedAside = 'Nov 2025 - Oct 2026';
const List<String> _initials = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
const List<String> _names = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];
const int _saturday = DateTime.saturday;
const int _daysInWeek = 7;
final DateRange _window = DateRange(
  DateTime.utc(2025, 11),
  DateTime.utc(2026, 11),
);

WeekdayAverage _weekday(int weekday, Decimal? average) {
  return WeekdayAverage(
    weekday: weekday,
    total: Decimal.zero,
    dayCount: average == null ? 0 : 1,
    average: average,
  );
}

DayOfWeekPattern _pattern(List<Decimal?> averages, {int? highest = _saturday}) {
  final weekdays = [
    for (var i = 0; i < averages.length; i++)
      _weekday(DateTime.monday + i, averages[i]),
  ];
  return DayOfWeekPattern(
    window: _window,
    weekdays: weekdays,
    highestWeekday: highest,
  );
}

List<Decimal?> _averages() => [
  for (var i = 0; i < _daysInWeek; i++) Decimal.fromInt(10 * (i + 1)),
];

void main() {
  test('maps seven bars Monday first labelled M T W T F S S', () {
    final tile = mapDayOfWeekPattern(_pattern(_averages()));

    expect(tile.bars.map((bar) => bar.label), _initials);
  });

  test('bar values equal the averages and carry a signed semantic label', () {
    final tile = mapDayOfWeekPattern(_pattern(_averages()));

    for (var i = 0; i < _daysInWeek; i++) {
      final average = Decimal.fromInt(10 * (i + 1));
      expect(tile.bars[i].value, chartValue(average));
      expect(tile.bars[i].status, MonthBarStatus.value);
      expect(
        tile.bars[i].semanticLabel,
        '${_names[i]} average ${formatSignedMoney(-average)}',
      );
    }
  });

  test('a null average is a blank bar with value 0 and no records label', () {
    final averages = _averages()..[2] = null;
    final tile = mapDayOfWeekPattern(_pattern(averages));

    expect(tile.bars[2].status, MonthBarStatus.blank);
    expect(tile.bars[2].value, 0);
    expect(tile.bars[2].semanticLabel, 'Wednesday no records');
  });

  test(r'a zero average reads S$0.00', () {
    final averages = _averages()..[0] = Decimal.zero;
    final tile = mapDayOfWeekPattern(_pattern(averages));

    expect(tile.bars[0].value, 0);
    expect(tile.bars[0].status, MonthBarStatus.value);
    expect(tile.bars[0].semanticLabel, r'Monday average S$0.00');
  });

  test('a negative average clamps to 0 and is signed plus', () {
    final averages = _averages()..[1] = Decimal.fromInt(-5);
    final tile = mapDayOfWeekPattern(_pattern(averages));

    expect(tile.bars[1].value, 0);
    expect(tile.bars[1].semanticLabel, r'Tuesday average +S$5.00');
  });

  test('selectedIndex follows the highest weekday', () {
    final tile = mapDayOfWeekPattern(_pattern(_averages()));

    expect(tile.selectedIndex, 5);
  });

  test('peak names the highest weekday with an expense amount', () {
    final tile = mapDayOfWeekPattern(_pattern(_averages()));

    expect(tile.peak?.title, 'Saturday is highest');
    expect(tile.peak?.sublabel, 'Average per Saturday');
    expect(tile.peak?.amount, r'-S$60.00');
    expect(tile.peak?.amountKind, AmountKind.expense);
    expect(tile.emptyMessage, isNull);
  });

  test('aside spans the window months and the qualifier is fixed', () {
    final tile = mapDayOfWeekPattern(_pattern(_averages()));

    expect(tile.aside, _expectedAside);
    expect(tile.qualifier, _qualifier);
  });

  test('without a highest weekday the tile is empty', () {
    final tile = mapDayOfWeekPattern(
      _pattern(List<Decimal?>.filled(_daysInWeek, null), highest: null),
    );

    expect(tile.emptyMessage, _emptyMessage);
    expect(tile.bars, isEmpty);
    expect(tile.peak, isNull);
    expect(tile.selectedIndex, isNull);
    expect(tile.aside, _expectedAside);
    expect(tile.qualifier, _qualifier);
  });
}
