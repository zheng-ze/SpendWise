import 'package:analysis/read_models/net_worth_series.dart';
import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ui/accounts/net_worth_trend/net_worth_trend_mapping.dart';
import 'package:spendwise/ui/format/money_format.dart';

final _today = DateTime.utc(2026, 10, 3);

Decimal _d(String value) => Decimal.parse(value);

NetWorthSeries _series(List<String> values, {bool datedAhead = false}) {
  final points = [
    for (var i = 0; i < values.length; i++)
      NetWorthPoint(
        month: DateTime.utc(2026, 10 - (values.length - 1 - i)),
        value: _d(values[i]),
      ),
  ];
  return NetWorthSeries(points: points, excludesDatedAhead: datedAhead);
}

NetWorthTrendTileView _tile(List<String> values, {bool datedAhead = false}) =>
    netWorthTrendTile(
      series: _series(values, datedAhead: datedAhead),
      today: _today,
    )!;

void main() {
  group('visibility', () {
    test('hidesWithoutASeries', () {
      expect(netWorthTrendTile(series: null, today: _today), isNull);
    });

    test('hidesWithNoPoints', () {
      expect(_noPoints(), isNull);
    });

    test('hidesWithOnePoint', () {
      expect(
        netWorthTrendTile(series: _series(['100']), today: _today),
        isNull,
      );
    });

    test('showsWithTwoPoints', () {
      expect(_tile(['100', '150']), isA<NetWorthTrendTileView>());
    });
  });

  group('copy', () {
    test('rangeCoversTheFirstAndLastValuedMonths', () {
      expect(_tile(['100', '150', '300']).aside, 'Aug 2026 - Oct 2026');
    });

    test('subLineNamesToday', () {
      expect(_tile(['100', '150']).subLine, 'Now, 3 October');
    });

    test('headlineIsTheSignedLatestValue', () {
      final tile = _tile(['100', '150', '300']);

      expect(tile.headline, '+S\$300.00');
      expect(tile.headlineValue, _d('300'));
    });

    test('changeShowsAmountMonthsAndPercent', () {
      final tile = _tile(['100', '150', '300']);

      expect(tile.change, '+S\$200.00 over 2 months, +200.0%');
      expect(tile.changeKind, AmountKind.income);
    });

    test('fallingValueShowsNegativeChange', () {
      final tile = _tile(['300', '100']);

      expect(tile.change, '-S\$200.00 over 1 month, -66.7%');
      expect(tile.changeKind, AmountKind.expense);
    });

    test('percentIsLeftOutWhenTheFirstValueIsNotPositive', () {
      final tile = _tile(['-50', '100']);

      expect(tile.change, '+S\$150.00 over 1 month');
    });

    test('unchangedValueShowsZeroChange', () {
      final tile = _tile(['100', '100']);

      expect(tile.change, 'S\$0.00 over 1 month, 0.0%');
      expect(tile.changeKind, AmountKind.transfer);
    });
  });

  group('note', () {
    test('noteIsAbsentWithoutDatedAheadEntries', () {
      expect(_tile(['100', '150']).note, isNull);
    });

    test('noteNamesTheExclusionWhenEntriesAreDatedAhead', () {
      final tile = _tile(['100', '150'], datedAhead: true);

      expect(tile.note, 'Excludes dated-ahead entries');
    });
  });

  group('chart', () {
    test('carriesOneValueAndMonthInitialPerPoint', () {
      final chart = _tile(['100', '150', '300']).chart;

      expect(chart.values, [100, 150, 300]);
      expect(chart.monthLabels, ['A', 'S', 'O']);
    });

    test('axisEnclosesTheValues', () {
      final chart = _tile(['100', '150', '300']).chart;

      expect(chart.minY, lessThanOrEqualTo(100));
      expect(chart.maxY, greaterThanOrEqualTo(300));
    });

    test('flatValuesStillGetAPositiveSpan', () {
      final chart = _tile(['100', '100']).chart;

      expect(chart.maxY, greaterThan(chart.minY));
    });

    test('valuesAreUnmodifiable', () {
      final chart = _tile(['100', '150']).chart;

      expect(() => chart.values.add(1), throwsUnsupportedError);
    });
  });

  group('value equality', () {
    test('equalInputsGiveEqualViews', () {
      final first = _tile(['100', '150', '300']);
      final second = _tile(['100', '150', '300']);

      expect(second, first);
      expect(second.hashCode, first.hashCode);
      expect(second.chart, first.chart);
      expect(second.chart.hashCode, first.chart.hashCode);
    });

    test('differentInputsGiveDifferentViews', () {
      final first = _tile(['100', '150', '300']);
      final second = _tile(['100', '150', '301']);

      expect(second, isNot(first));
      expect(second.chart, isNot(first.chart));
    });
  });
}

NetWorthTrendTileView? _noPoints() => netWorthTrendTile(
  series: NetWorthSeries(points: const []),
  today: _today,
);
