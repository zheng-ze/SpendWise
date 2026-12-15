import 'package:analysis/insights/insight_rules.dart';
import 'package:analysis/insights/matched_day_insights.dart';
import 'package:analysis/read_models/synthetic_buckets.dart';
import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ui/format/analysis_bucket_name.dart';
import 'package:spendwise/ui/format/date_format.dart';
import 'package:spendwise/ui/format/money_format.dart';
import 'package:spendwise/ui/stats/trends/trends_breakdown.dart';
import 'package:spendwise/ui/stats/trends/trends_movers_mapping.dart';
import 'package:spendwise/ui/stats/trends/trends_tiles.dart';

const _foodID = '3f2b8c1e-9a4d-4e6f-8b7a-1c2d3e4f5a6b';
const _unknownID = '7a1c9e2d-5b3f-4a8c-9d6e-0f1a2b3c4d5e';
const _foodName = 'Food';

final _observedWindow = DateRange(
  DateTime.utc(2026, 11, 1),
  DateTime.utc(2026, 11, 4),
);
final _singleDayWindow = DateRange(
  DateTime.utc(2026, 11, 1),
  DateTime.utc(2026, 11, 2),
);
final _septemberWindow = DateRange(
  DateTime.utc(2026, 9, 1),
  DateTime.utc(2026, 9, 4),
);
final _octoberWindow = DateRange(
  DateTime.utc(2026, 10, 1),
  DateTime.utc(2026, 10, 4),
);
final _augustWindow = DateRange(
  DateTime.utc(2026, 8, 1),
  DateTime.utc(2026, 8, 4),
);

final Map<String, TrendsCategory> _categories = {
  _foodID: (name: _foodName, parentID: null, savedHex: '#112233'),
};

CategoryChange _change({
  String? bucketID = _foodID,
  String observed = '50',
  String usual = '30',
  String difference = '20',
  String? percent = '10',
}) {
  return CategoryChange(
    bucketID: bucketID,
    observedTotal: Decimal.parse(observed),
    observedExpenseCount: 1,
    baselineEvidence: const [],
    baselineTotal: Decimal.parse(usual),
    baselineExpenseCount: 1,
    usualMean: Decimal.parse(usual),
    difference: Decimal.parse(difference),
    relativeChangePercent: percent == null ? null : Decimal.parse(percent),
  );
}

MatchedDayInsights _insights({
  InsightState state = InsightState.available,
  DateRange? observedWindow,
  int elapsedDayCount = 3,
  List<DateRange>? baselineWindows,
  List<CategoryChange> changes = const [],
}) {
  return MatchedDayInsights(
    today: DateTime.utc(2026, 11, 3),
    selectedMonth: DateTime.utc(2026, 11, 1),
    firstRecordMonth: DateTime.utc(2026, 8, 1),
    observedWindow: observedWindow ?? _observedWindow,
    elapsedDayCount: elapsedDayCount,
    state: state,
    baselineWindows: baselineWindows ?? [_octoberWindow],
    changes: changes,
  );
}

TrendsCategoryMovers _map(MatchedDayInsights insights) {
  return mapCategoryMovers(insights, categories: _categories);
}

TrendsMoverRow _singleRow(CategoryChange change) {
  return _map(_insights(changes: [change])).rows.single;
}

void main() {
  test('history needed shows the history message with no rows', () {
    final result = _map(
      _insights(state: InsightState.historyNeeded, changes: [_change()]),
    );

    expect(result.rows, isEmpty);
    expect(result.aside, isNull);
    expect(result.qualifier, isNull);
    expect(result.emptyMessage, contains('More daily history needed'));
  });

  test('available with no changes shows the empty message and keeps aside', () {
    final insights = _insights();

    final result = _map(insights);

    expect(result.rows, isEmpty);
    expect(result.emptyMessage, contains('No category stands out'));
    expect(result.aside, formatWeekRange(insights.observedWindow));
    expect(result.qualifier, contains(formatMonthName(_octoberWindow.start)));
  });

  test('rows keep the read order and are not capped', () {
    final ids = [
      for (var i = 0; i < 5; i++) '00000000-0000-4000-8000-00000000000$i',
    ];
    final changes = [for (final id in ids) _change(bucketID: id)];
    final expectedNames = [for (var i = 0; i < ids.length; i++) 'Category $i'];
    final categories = <String, TrendsCategory>{
      for (var i = 0; i < ids.length; i++)
        ids[i]: (name: expectedNames[i], parentID: null, savedHex: '#112233'),
    };

    final result = mapCategoryMovers(
      _insights(changes: changes),
      categories: categories,
    );

    expect(result.rows.map((row) => row.name), expectedNames);
    expect(result.rows, hasLength(5));
    expect(result.emptyMessage, isNull);
  });

  test(
    'a rise is up, expense kind, with a signed positive amount and percent',
    () {
      final row = _singleRow(_change(difference: '20', percent: '12.34'));

      expect(row.direction, TrendsMoverDirection.up);
      expect(row.amountKind, AmountKind.expense);
      expect(row.amount, formatSignedMoney(Decimal.parse('20')));
      expect(row.amount, startsWith('+'));
      expect(row.percent, '+12.3%');
    },
  );

  test('a fall is down, income kind, with a negative amount and percent', () {
    final row = _singleRow(
      _change(observed: '10', usual: '30', difference: '-20', percent: '-8.76'),
    );

    expect(row.direction, TrendsMoverDirection.down);
    expect(row.amountKind, AmountKind.income);
    expect(row.amount, formatSignedMoney(Decimal.parse('-20')));
    expect(row.amount, startsWith('-'));
    expect(row.percent, '-8.8%');
  });

  test('a null relative change gives a null percent', () {
    final row = _singleRow(_change(percent: null));

    expect(row.percent, isNull);
  });

  test('name comes from the categories map when the bucket is known', () {
    final row = _singleRow(_change(bucketID: _foodID));

    expect(row.name, _foodName);
  });

  test('name falls back to the bucket name for null and unknown buckets', () {
    final result = _map(
      _insights(
        changes: [
          _change(bucketID: null),
          _change(bucketID: _unknownID),
        ],
      ),
    );

    final names = result.rows.map((row) => row.name).toList();
    expect(names, [uncategorizedName, uncategorizedName]);
  });

  test('name for a synthetic transfer bucket is not Uncategorized', () {
    final savingsBucketID = syntheticTransferExpenseBucketID(
      AccountType.savings,
    );

    final row = _singleRow(_change(bucketID: savingsBucketID));

    expect(row.name, 'Savings transfers');
    expect(row.name, isNot(uncategorizedName));
  });

  test('qualifier names one baseline month', () {
    final result = _map(_insights(baselineWindows: [_octoberWindow]));

    expect(result.qualifier, contains(formatMonthName(_octoberWindow.start)));
    expect(result.qualifier, isNot(contains(' and ')));
  });

  test('qualifier joins two baseline months with and', () {
    final result = _map(
      _insights(baselineWindows: [_septemberWindow, _octoberWindow]),
    );

    final september = formatMonthName(_septemberWindow.start);
    final october = formatMonthName(_octoberWindow.start);
    expect(result.qualifier, contains('$september and $october'));
  });

  test('qualifier joins three baseline months with commas and and', () {
    final result = _map(
      _insights(
        baselineWindows: [_augustWindow, _septemberWindow, _octoberWindow],
      ),
    );

    final august = formatMonthName(_augustWindow.start);
    final september = formatMonthName(_septemberWindow.start);
    final october = formatMonthName(_octoberWindow.start);
    expect(result.qualifier, contains('$august, $september and $october'));
  });

  test('aside uses the single-day format when one day has elapsed', () {
    final result = _map(
      _insights(observedWindow: _singleDayWindow, elapsedDayCount: 1),
    );

    expect(result.aside, formatDayMonthLong(_singleDayWindow.start));
  });

  test('aside uses the week range when several days have elapsed', () {
    final result = _map(_insights(elapsedDayCount: 3));

    expect(result.aside, formatWeekRange(_observedWindow));
  });

  test('caption includes the observed total and the usual mean', () {
    final row = _singleRow(_change(observed: '1234.5', usual: '99.25'));

    expect(row.caption, contains(formatMoney(Decimal.parse('1234.5'))));
    expect(row.caption, contains(formatMoney(Decimal.parse('99.25'))));
  });
}
