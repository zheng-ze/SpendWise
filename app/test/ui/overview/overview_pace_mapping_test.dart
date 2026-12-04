import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ledger/analysis/summaries/month_pace.dart';
import 'package:spendwise/ui/format/money_format.dart';
import 'package:spendwise/ui/overview/overview_constants.dart';
import 'package:spendwise/ui/overview/overview_pace_mapping.dart';

const _daysInMonth = 30;

MonthPace _pace({
  int todayDay = 10,
  String spent = '0',
  String? usualMonth,
  String usualByToday = '0',
}) {
  final spentSoFar = Decimal.parse(spent);
  final usual = usualMonth == null
      ? null
      : UsualPace(
          usualMonth: Decimal.parse(usualMonth),
          usualByToday: Decimal.parse(usualByToday),
          gap: spentSoFar - Decimal.parse(usualByToday),
        );
  return MonthPace(
    month: DateTime.utc(2026, 11),
    today: DateTime.utc(2026, 11, todayDay),
    daysInMonth: _daysInMonth,
    daysAfterToday: _daysInMonth - todayDay,
    cumulativeSpend: [
      for (var day = 1; day <= todayDay; day++)
        DaySpend(
          day: DateTime.utc(2026, 11, day),
          cumulative: day == todayDay ? spentSoFar : Decimal.zero,
        ),
    ],
    spentSoFar: spentSoFar,
    completeMonthCount: 3,
    usual: usual,
  );
}

OverviewPaceAvailable _available(MonthPace pace) {
  return overviewPaceVsUsual(pace) as OverviewPaceAvailable;
}

String _money(String amount) => formatMoney(Decimal.parse(amount));

void main() {
  test('needs history when there is no usual', () {
    final result = overviewPaceVsUsual(_pace());

    expect(result, const OverviewPaceHistoryNeeded());
  });

  test('reads ahead with the gap magnitude when spend exceeds usual', () {
    final result = _available(
      _pace(spent: '150', usualMonth: '300', usualByToday: '100'),
    );

    expect(result.direction, OverviewPaceDirection.ahead);
    expect(result.gap, _money('50'));
  });

  test('reads behind with the gap magnitude when spend is under usual', () {
    final result = _available(
      _pace(spent: '60', usualMonth: '300', usualByToday: '100'),
    );

    expect(result.direction, OverviewPaceDirection.behind);
    expect(result.gap, _money('40'));
  });

  test('a gap of exactly zero reads behind', () {
    final result = _available(
      _pace(spent: '100', usualMonth: '300', usualByToday: '100'),
    );

    expect(result.direction, OverviewPaceDirection.behind);
    expect(result.gap, _money('0'));
  });

  test('summarises spend and usual by the day', () {
    final result = _available(
      _pace(spent: '150', usualMonth: '300', usualByToday: '100'),
    );

    expect(
      result.summary,
      '${_money('150')} spent by 10 November; usual by now ${_money('100')}.',
    );
  });

  test('labels the month and marks today', () {
    final result = _available(_pace(usualMonth: '300'));

    expect(result.monthLabel, 'November');
    expect(result.chart.todayDay, 10);
    expect(result.chart.daysInMonth, _daysInMonth);
  });

  test('usual line runs from one day of usual to the full usual month', () {
    final chart = _available(_pace(usualMonth: '300')).chart;

    expect(chart.usualStart, 300 / _daysInMonth);
    expect(chart.usualEnd, 300);
  });

  test('has one spent point per elapsed day', () {
    final chart = _available(_pace(spent: '25', usualMonth: '300')).chart;

    expect(chart.spent, hasLength(10));
    expect(chart.spent.last, 25);
  });

  test('day one gives a single spent point', () {
    final chart = _available(_pace(todayDay: 1, spent: '5', usualMonth: '300'))
        .chart;

    expect(chart.spent, [5]);
  });

  test('top covers the larger of usual and spend', () {
    final spendLead = _available(_pace(spent: '500', usualMonth: '300')).chart;
    final usualLead = _available(_pace(spent: '20', usualMonth: '300')).chart;

    expect(spendLead.maxY, 500);
    expect(usualLead.maxY, 300);
  });

  test('top keeps a floor when usual and spend are both zero', () {
    final chart = _available(_pace(usualMonth: '0')).chart;

    expect(chart.maxY, greaterThanOrEqualTo(overviewPaceMinimumTop));
  });
}
