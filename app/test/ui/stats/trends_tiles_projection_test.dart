import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:spendwise/ledger/analysis/analysis_query_result.dart';
import 'package:spendwise/ledger/analysis/breakdowns/category_breakdown.dart'
    as analysis;
import 'package:spendwise/ledger/analysis/breakdowns/scoped_trend.dart';
import 'package:spendwise/ledger/analysis/insights/matched_day_insights.dart';
import 'package:spendwise/ledger/analysis/summaries/day_of_week_pattern.dart';
import 'package:spendwise/ledger/analysis/summaries/fixed_vs_flexible.dart';
import 'package:spendwise/ledger/analysis/summaries/savings_rate.dart';
import 'package:spendwise/ledger/analysis/summaries/trends_period.dart';
import 'package:spendwise/ledger/analysis_cache.dart';
import 'package:spendwise/ledger/analysis_queries.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/settings/display_preferences.dart' as settings;
import 'package:spendwise/ui/stats/trends/trends_body.dart';
import 'package:spendwise/ui/stats/trends/trends_breakdown.dart';
import 'package:spendwise/ui/stats/trends/trends_intent.dart';
import 'package:spendwise/ui/stats/trends/trends_projection.dart';
import 'package:spendwise/ui/stats/trends/trends_tiles.dart';
import 'package:spendwise/ui/stats/trends/trends_tiles_projection.dart';

import '../../ledger/analysis_test_support.dart';
import 'trends_test_support.dart';

final _today = DateTime.utc(2026, 10, 15);
const _julySlot = 6;
const _firstReadName = 'movers';

typedef _Rewrite<T> = AnalysisQueryResult<T> Function(AnalysisQueryResult<T>);

Ledger _populated() {
  final ledger = emptyTrendsLedger();
  addTrendsEntry(ledger, '-40', DateTime.utc(2026, 7, 4));
  addTrendsEntry(ledger, '-25', DateTime.utc(2026, 10, 2));
  addTrendsEntry(ledger, '300', DateTime.utc(2026, 10, 3));
  return ledger;
}

class _ScriptedQueries extends AnalysisQueries {
  _ScriptedQueries({
    required super.ledger,
    required super.cache,
    required super.today,
  });

  final List<String> reads = [];
  _Rewrite<MatchedDayInsights>? movers;
  _Rewrite<FixedVsFlexible>? fixed;
  _Rewrite<SavingsRate>? savings;
  _Rewrite<DayOfWeekPattern>? dayOfWeek;
  _Rewrite<TrendsPeriod>? trendsPeriod;

  @override
  AnalysisQueryResult<MatchedDayInsights> readCategoryMovers() {
    reads.add(_firstReadName);
    final real = super.readCategoryMovers();
    return movers?.call(real) ?? real;
  }

  @override
  AnalysisQueryResult<FixedVsFlexible> readFixedVsFlexible({
    required DateTime endMonth,
  }) {
    reads.add('fixed');
    final real = super.readFixedVsFlexible(endMonth: endMonth);
    return fixed?.call(real) ?? real;
  }

  @override
  AnalysisQueryResult<SavingsRate> readSavingsRate({
    required DateTime endMonth,
  }) {
    reads.add('savings');
    final real = super.readSavingsRate(endMonth: endMonth);
    return savings?.call(real) ?? real;
  }

  @override
  AnalysisQueryResult<DayOfWeekPattern> readDayOfWeekPattern({
    required DateTime endMonth,
  }) {
    reads.add('dayOfWeek');
    final real = super.readDayOfWeekPattern(endMonth: endMonth);
    return dayOfWeek?.call(real) ?? real;
  }

  @override
  AnalysisQueryResult<TrendsPeriod> readTrendsPeriod({
    required DateTime endPeriod,
    required AnalysisPeriodMode mode,
    required CategoryKind kind,
    required analysis.BreakdownLevel level,
  }) {
    final real = super.readTrendsPeriod(
      endPeriod: endPeriod,
      mode: mode,
      kind: kind,
      level: level,
    );
    return trendsPeriod?.call(real) ?? real;
  }
}

class _Scripted {
  _Scripted(this.ledger, this.queries);

  final Ledger ledger;
  final _ScriptedQueries queries;

  TrendsContext get context =>
      TrendsContext(currentMonth: monthSerial(_today), bounds: _bounds());

  TrendsBounds _bounds() {
    final first = queries.readFirstRecordMonth().value;
    return TrendsBounds.fromFirstRecord(first, monthSerial(_today));
  }

  TrendsIntent get initial => TrendsIntent.initial(_today);

  TrendsIntent get yearIntent => initial.withMode(TrendsMode.year, context);

  TrendsBody project(TrendsIntent intent) {
    return projectTrends(
      queries: queries,
      intent: intent,
      today: _today,
      ledgerRevision: ledger.revision,
      categories: const <String, TrendsCategory>{},
      preferences: (
        chart: settings.BreakdownChart.donut,
        level: settings.BreakdownLevel.categories,
        colours: settings.ChartColours.categoryColours,
      ),
    );
  }

  TrendsTiles tiles(TrendsIntent intent) {
    final body = project(intent);
    expect(body, isA<TrendsReadyBody>());
    return (body as TrendsReadyBody).tiles;
  }
}

Future<_Scripted> _scripted({Ledger? ledger, DateTime? queriesToday}) async {
  final source = ledger ?? _populated();
  final cache = AnalysisCache(runner: syncComputeRunner)
    ..start(source.bus, sourceRevision: () => source.revision);
  final queries = _ScriptedQueries(
    ledger: source,
    cache: cache,
    today: queriesToday ?? _today,
  );
  addTearDown(() async {
    queries.dispose();
    await cache.dispose();
  });
  await pumpEventQueue();
  return _Scripted(source, queries);
}

AnalysisQueryResult<T> _failed<T>(AnalysisQueryResult<T> real) {
  return AnalysisQueryResult<T>(
    value: null,
    state: AnalysisQueryState.failed,
    sourceRevision: real.sourceRevision,
    failure: StateError('read failed'),
  );
}

AnalysisQueryResult<T> _stale<T>(AnalysisQueryResult<T> real) {
  return AnalysisQueryResult<T>(
    value: real.value,
    state: AnalysisQueryState.ready,
    sourceRevision: (real.sourceRevision ?? 0) + 1,
  );
}

AnalysisQueryResult<T> _withValue<T>(AnalysisQueryResult<T> real, T value) {
  return AnalysisQueryResult<T>(
    value: value,
    state: AnalysisQueryState.ready,
    sourceRevision: real.sourceRevision,
  );
}

AnalysisQueryResult<SavingsRate> _savingsForOtherMonth(
  AnalysisQueryResult<SavingsRate> real,
) {
  final value = real.value!;
  final other = SavingsRate(
    endMonth: DateTime.utc(value.endMonth.year - 1, value.endMonth.month),
    months: value.months,
    averageRatePercent: value.averageRatePercent,
    averagedMonthCount: value.averagedMonthCount,
  );
  return _withValue(real, other);
}

AnalysisQueryResult<FixedVsFlexible> _fixedForOtherMonth(
  AnalysisQueryResult<FixedVsFlexible> real,
) {
  final value = real.value!;
  final other = FixedVsFlexible(
    endMonth: DateTime.utc(value.endMonth.year - 1, value.endMonth.month),
    window: value.window,
    total: value.total,
    plannedRecurring: value.plannedRecurring,
    everyday: value.everyday,
    plannedSharePercent: value.plannedSharePercent,
    everydaySharePercent: value.everydaySharePercent,
  );
  return _withValue(real, other);
}

AnalysisQueryResult<DayOfWeekPattern> _dayOfWeekForOtherWindow(
  AnalysisQueryResult<DayOfWeekPattern> real,
) {
  final value = real.value!;
  final shifted = DateRange(
    DateTime.utc(value.window.start.year - 1, value.window.start.month),
    DateTime.utc(value.window.end.year - 1, value.window.end.month),
  );
  final other = DayOfWeekPattern(
    window: shifted,
    weekdays: value.weekdays,
    highestWeekday: value.highestWeekday,
  );
  return _withValue(real, other);
}

Ledger _twoYears() {
  final ledger = _populated();
  addTrendsEntry(ledger, '-90', DateTime.utc(2025, 3, 9));
  addTrendsEntry(ledger, '500', DateTime.utc(2025, 3, 10));
  return ledger;
}

TrendsIntent _kindIntent(_Scripted scripted, TrendsIntent from) {
  return from.withKind(TrendsKind.income, scripted.context);
}

void _expectReady(TrendsTiles tiles) {
  expect(tiles.categoryMovers, isA<TrendsTileReady<TrendsCategoryMovers>>());
  expect(tiles.fixedVsFlexible, isA<TrendsTileReady<TrendsFixedVsFlexible>>());
  expect(tiles.savingsRate, isA<TrendsTileReady<TrendsSavingsRate>>());
  expect(tiles.dayOfWeek, isA<TrendsTileReady<TrendsDayOfWeek>>());
}

void _expectNoTileReads(_Scripted scripted) {
  expect(scripted.queries.reads, isNot(contains(_firstReadName)));
  expect(scripted.queries.reads, isNot(contains('fixed')));
  expect(scripted.queries.reads, isNot(contains('savings')));
  expect(scripted.queries.reads, isNot(contains('dayOfWeek')));
}

void main() {
  setUp(silenceDebugPrint);

  group('trendsTilesEndMonth', () {
    final current = monthSerial(_today);

    test('month mode uses the selected month, including a future one', () {
      final future = monthSerial(DateTime.utc(2027, 3));

      final end = trendsTilesEndMonth(
        mode: TrendsMode.month,
        selected: future,
        currentMonth: current,
      );

      expect(end, DateTime.utc(2027, 3));
    });

    test('year mode in a past year gives December', () {
      final end = trendsTilesEndMonth(
        mode: TrendsMode.year,
        selected: 2025,
        currentMonth: current,
      );

      expect(end, DateTime.utc(2025, 12));
    });

    test('year mode in the current year clamps to the current month', () {
      final end = trendsTilesEndMonth(
        mode: TrendsMode.year,
        selected: 2026,
        currentMonth: current,
      );

      expect(end, DateTime.utc(2026, 10));
    });
  });

  group('ready body tiles', () {
    test('month mode carries ready tiles', () async {
      final scripted = await _scripted();

      _expectReady(scripted.tiles(scripted.initial));
    });

    test('year mode carries ready tiles', () async {
      final scripted = await _scripted();

      _expectReady(scripted.tiles(scripted.yearIntent));
    });

    test('Fixed vs flexible and Savings rate are equal under both kinds in month mode', () async {
      final scripted = await _scripted();
      final expense = scripted.tiles(scripted.initial);

      final income = scripted.tiles(_kindIntent(scripted, scripted.initial));

      _expectReady(income);
      expect(income.fixedVsFlexible, expense.fixedVsFlexible);
      expect(income.savingsRate, expense.savingsRate);
      expect(income.dayOfWeek, expense.dayOfWeek);
      expect(income.categoryMovers, expense.categoryMovers);
    });

    test('Fixed vs flexible and Savings rate are equal under both kinds in year mode', () async {
      final scripted = await _scripted();
      final expense = scripted.tiles(scripted.yearIntent);

      final income = scripted.tiles(_kindIntent(scripted, scripted.yearIntent));

      _expectReady(income);
      expect(income.fixedVsFlexible, expense.fixedVsFlexible);
      expect(income.savingsRate, expense.savingsRate);
      expect(income.dayOfWeek, expense.dayOfWeek);
      expect(income.categoryMovers, expense.categoryMovers);
    });
  });

  group('following the period', () {
    test('selecting another slot changes Fixed vs flexible and Savings rate, not the movers', () async {
      final scripted = await _scripted();
      final before = scripted.tiles(scripted.initial);

      final after = scripted.tiles(
        scripted.initial.withSlot(_julySlot, scripted.context),
      );

      expect(after.fixedVsFlexible, isNot(before.fixedVsFlexible));
      expect(after.savingsRate, isNot(before.savingsRate));
      expect(after.dayOfWeek, isNot(before.dayOfWeek));
      expect(after.categoryMovers, before.categoryMovers);
    });

    test('stepping a page changes Fixed vs flexible and Savings rate, not the movers', () async {
      final scripted = await _scripted();
      final before = scripted.tiles(scripted.initial);

      final stepped = scripted.initial.pagedPrevious(scripted.context);
      final after = scripted.tiles(stepped);

      expect(after.fixedVsFlexible, isNot(before.fixedVsFlexible));
      expect(after.savingsRate, isNot(before.savingsRate));
      expect(after.dayOfWeek, isNot(before.dayOfWeek));
      expect(after.categoryMovers, before.categoryMovers);
    });

    test(
      'switching from month to year mode leaves the movers unchanged',
      () async {
        final scripted = await _scripted();
        final month = scripted.tiles(scripted.initial);

        final year = scripted.tiles(scripted.yearIntent);

        expect(year.categoryMovers, month.categoryMovers);
      },
    );

    test('selecting another year changes Fixed vs flexible and Savings rate, not the movers', () async {
      final scripted = await _scripted(ledger: _twoYears());
      final before = scripted.tiles(scripted.yearIntent);

      final previousYear = scripted.yearIntent.withSlot(1, scripted.context);
      final after = scripted.tiles(previousYear);

      expect(after.fixedVsFlexible, isNot(before.fixedVsFlexible));
      expect(after.savingsRate, isNot(before.savingsRate));
      expect(after.dayOfWeek, isNot(before.dayOfWeek));
      expect(after.categoryMovers, before.categoryMovers);
    });
  });

  group('read failure stays inside the tile', () {
    test('a failed Category movers read fails only that tile', () async {
      final scripted = await _scripted();
      scripted.queries.movers = _failed;

      final tiles = scripted.tiles(scripted.initial);

      expect(
        tiles.categoryMovers,
        isA<TrendsTileFailed<TrendsCategoryMovers>>(),
      );
      expect(
        tiles.fixedVsFlexible,
        isA<TrendsTileReady<TrendsFixedVsFlexible>>(),
      );
      expect(tiles.savingsRate, isA<TrendsTileReady<TrendsSavingsRate>>());
    });

    test('a failed Fixed vs flexible read fails only that tile', () async {
      final scripted = await _scripted();
      scripted.queries.fixed = _failed;

      final tiles = scripted.tiles(scripted.initial);

      expect(
        tiles.fixedVsFlexible,
        isA<TrendsTileFailed<TrendsFixedVsFlexible>>(),
      );
      expect(
        tiles.categoryMovers,
        isA<TrendsTileReady<TrendsCategoryMovers>>(),
      );
    });

    test('a failed Savings rate read fails only that tile', () async {
      final scripted = await _scripted();
      scripted.queries.savings = _failed;

      final tiles = scripted.tiles(scripted.initial);

      expect(tiles.savingsRate, isA<TrendsTileFailed<TrendsSavingsRate>>());
      expect(
        tiles.categoryMovers,
        isA<TrendsTileReady<TrendsCategoryMovers>>(),
      );
    });

    test('a failed Day-of-week pattern read fails only that tile', () async {
      final scripted = await _scripted();
      scripted.queries.dayOfWeek = _failed;

      final tiles = scripted.tiles(scripted.initial);

      expect(tiles.dayOfWeek, isA<TrendsTileFailed<TrendsDayOfWeek>>());
      expect(
        tiles.categoryMovers,
        isA<TrendsTileReady<TrendsCategoryMovers>>(),
      );
    });
  });

  group('tile guards', () {
    test(
      'a Day-of-week pattern read for another window fails the tile',
      () async {
        final scripted = await _scripted();
        scripted.queries.dayOfWeek = _dayOfWeekForOtherWindow;

        final tiles = scripted.tiles(scripted.initial);

        expect(tiles.dayOfWeek, isA<TrendsTileFailed<TrendsDayOfWeek>>());
      },
    );

    test('a ready result from another revision is pending', () async {
      final scripted = await _scripted();
      scripted.queries.movers = _stale;

      final tiles = scripted.tiles(scripted.initial);

      expect(
        tiles.categoryMovers,
        isA<TrendsTilePending<TrendsCategoryMovers>>(),
      );
    });

    test('a Savings rate read for another end month fails the tile', () async {
      final scripted = await _scripted();
      scripted.queries.savings = _savingsForOtherMonth;

      final tiles = scripted.tiles(scripted.initial);

      expect(tiles.savingsRate, isA<TrendsTileFailed<TrendsSavingsRate>>());
    });

    test(
      'a Fixed vs flexible read for another end month fails the tile',
      () async {
        final scripted = await _scripted();
        scripted.queries.fixed = _fixedForOtherMonth;

        final tiles = scripted.tiles(scripted.initial);

        expect(
          tiles.fixedVsFlexible,
          isA<TrendsTileFailed<TrendsFixedVsFlexible>>(),
        );
      },
    );
  });

  group('bodies without tiles make no tile reads', () {
    test('an empty body', () async {
      final scripted = await _scripted(ledger: emptyTrendsLedger());

      final body = scripted.project(scripted.initial);

      expect(body, isA<TrendsEmptyBody>());
      _expectNoTileReads(scripted);
    });

    test('a loading body', () async {
      final scripted = await _scripted(queriesToday: DateTime.utc(2026, 9, 30));

      final body = scripted.project(scripted.initial);

      expect(body, isA<TrendsLoadingBody>());
      _expectNoTileReads(scripted);
    });

    test('an error body', () async {
      final scripted = await _scripted();
      scripted.queries.trendsPeriod = _failed;

      final body = scripted.project(scripted.initial);

      expect(body, isA<TrendsErrorBody>());
      _expectNoTileReads(scripted);
    });
  });
}
