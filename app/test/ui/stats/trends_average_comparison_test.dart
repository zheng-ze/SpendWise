import 'package:analysis/analysis_query_result.dart';
import 'package:analysis/breakdowns/scoped_trend.dart';
import 'package:analysis/queries/trends_page_query.dart';
import 'package:analysis/summaries/trends_page.dart';
import 'package:analysis/summaries/trends_period.dart';
import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/boot/providers.dart';
import 'package:spendwise/ledger/analysis_cache.dart';
import 'package:spendwise/ledger/analysis_queries.dart';
import 'package:spendwise/settings/display_preferences.dart' as settings;
import 'package:spendwise/ui/common/base/section_state.dart';
import 'package:spendwise/ui/stats/trends/trends_average_comparison.dart';
import 'package:spendwise/ui/stats/trends/trends_body.dart';
import 'package:spendwise/ui/stats/trends/trends_breakdown.dart';

import '../../support/fixed_analysis_queries.dart';
import '../../support/query_stubs.dart';
import 'trends_test_support.dart';

void main() {
  test('joins averages by full identity in selected-row order', () {
    final selected = _breakdown([
      _row('shared', 'main', false),
      _row('shared', 'main', true),
    ]);
    final comparison = projectTrendsAverageComparison(
      breakdown: selected,
      averages: [
        _average('shared', 'main', true, Decimal.fromInt(20)),
        _average('shared', 'main', false, Decimal.fromInt(10)),
      ],
      mode: AnalysisPeriodMode.month,
      kind: CategoryKind.expense,
    );

    expect(comparison?.header, 'Monthly average');
    expect(comparison?.rows.map((row) => row.isDirect), [false, true]);
    expect(comparison?.rows.map((row) => row.formattedMean), [
      '-10.00',
      '-20.00',
    ]);
  });

  test('preserves a zero mean and renders a null mean as unavailable', () {
    final comparison = projectTrendsAverageComparison(
      breakdown: _breakdown([_row('a', 'a', false), _row('b', 'b', false)]),
      averages: [
        _average('a', 'a', false, Decimal.zero),
        _average('b', 'b', false, null),
      ],
      mode: AnalysisPeriodMode.year,
      kind: CategoryKind.expense,
    );

    expect(comparison?.header, 'Yearly average');
    expect(comparison?.rows.map((row) => row.formattedMean), [
      '0.00',
      'Unavailable',
    ]);
    final incomeComparison = projectTrendsAverageComparison(
      breakdown: _breakdown([_row('a', 'a', false)]),
      averages: [_average('a', 'a', false, Decimal.zero)],
      mode: AnalysisPeriodMode.month,
      kind: CategoryKind.income,
    );
    expect(incomeComparison?.rows.single.formattedMean, '0.00');
  });

  test('rejects a missing selected identity', () {
    final comparison = projectTrendsAverageComparison(
      breakdown: _breakdown([_row('missing', 'missing', false)]),
      averages: [],
      mode: AnalysisPeriodMode.month,
      kind: CategoryKind.expense,
    );

    expect(comparison, isNull);
  });

  test('rejects a duplicated average identity', () {
    final comparison = projectTrendsAverageComparison(
      breakdown: _breakdown([_row('a', 'a', false)]),
      averages: [
        _average('a', 'a', false, Decimal.one),
        _average('a', 'a', false, Decimal.one),
      ],
      mode: AnalysisPeriodMode.month,
      kind: CategoryKind.expense,
    );

    expect(comparison, isNull);
  });

  test(
    'ready month and year bodies retain their mode-specific usual data',
    () async {
      final today = DateTime.utc(2026, 10, 3);
      final harness = await readyHarness(
        ledger: seededTrendsLedger(today),
        today: today,
      );

      expect(harness.ready.averageComparison.header, 'Monthly average');
      expect(harness.ready.usual, isNotNull);

      harness.viewModel.setMode(AnalysisPeriodMode.year);
      await harness.settle();

      expect(harness.ready.averageComparison.header, 'Yearly average');
      expect(harness.ready.usual, isNull);
    },
  );

  test('empty ledger remains empty in month and year modes', () async {
    final today = DateTime.utc(2026, 10, 3);
    final harness = await readyHarness(
      ledger: emptyTrendsLedger(),
      today: today,
    );

    expect(harness.body, isTrendsEmpty);
    harness.viewModel.setMode(AnalysisPeriodMode.year);
    await harness.settle();
    expect(harness.body, isTrendsEmpty);
  });

  test('month and year projection reject missing selected averages', () async {
    final today = DateTime.utc(2026, 10, 3);
    final harness = await _harnessWithOmittedAverages(today);
    await harness.settle();

    expect(harness.body, const SectionFailed<TrendsBody>());
    harness.viewModel.setMode(AnalysisPeriodMode.year);
    await harness.settle();
    expect(harness.body, const SectionFailed<TrendsBody>());
  });
}

Future<TrendsHarness> _harnessWithOmittedAverages(DateTime today) async {
  final ledger = seededTrendsLedger(today);
  final cache = AnalysisCache(runner: syncComputeRunner);
  final queries = _OmittedAverageQueries(
    ledger: ledger,
    cache: cache,
    today: today,
  );
  addTearDown(() async {
    cache.dispose();
  });
  await pumpEventQueue();
  return TrendsHarness(
    ledger: ledger,
    today: today,
    overrides: [
      analysisQueriesProvider.overrideWith(() => FixedAnalysisQueries(queries)),
    ],
  );
}

class _OmittedAverageQueries extends AnalysisQueries with QueryStubs {
  _OmittedAverageQueries({
    required super.ledger,
    required super.cache,
    required super.today,
  }) {
    stub<TrendsPageQuery, TrendsPage>((_, real) {
      final result = real();
      final altered = switch (result.value) {
        final MonthTrendsPage page => _monthWithoutLastAverage(page),
        final YearTrendsPage page => _yearWithoutLastAverage(page),
        null => null,
      };
      return AnalysisQueryResult<TrendsPage>(
        value: altered,
        state: result.state,
        sourceRevision: result.sourceRevision,
      );
    });
  }
}

MonthTrendsPage _monthWithoutLastAverage(MonthTrendsPage page) {
  final summary = page.period;
  return MonthTrendsPage(
    today: page.today,
    currentMonth: page.currentMonth,
    firstRecordMonth: page.firstRecordMonth,
    bounds: page.bounds,
    basis: page.basis,
    selectedPeriod: page.selectedPeriod,
    selectedBreakdown: page.selectedBreakdown,
    usual: page.usual,
    period: MonthTrendsPeriod(
      today: summary.today,
      firstRecordMonth: summary.firstRecordMonth,
      breakdown: summary.breakdown,
      averages: _withoutLastAverage(summary.averages),
      spread: summary.spread,
      highestMonth: summary.highestMonth,
    ),
  );
}

YearTrendsPage _yearWithoutLastAverage(YearTrendsPage page) {
  final summary = page.period;
  return YearTrendsPage(
    today: page.today,
    currentMonth: page.currentMonth,
    firstRecordMonth: page.firstRecordMonth,
    bounds: page.bounds,
    basis: page.basis,
    selectedPeriod: page.selectedPeriod,
    selectedBreakdown: page.selectedBreakdown,
    period: YearTrendsPeriod(
      today: summary.today,
      firstRecordMonth: summary.firstRecordMonth,
      breakdown: summary.breakdown,
      averages: _withoutLastAverage(summary.averages),
      spread: summary.spread,
      highestYear: summary.highestYear,
    ),
  );
}

CategoryPeriodAverages _withoutLastAverage(CategoryPeriodAverages averages) =>
    CategoryPeriodAverages(
      completePeriodCount: averages.completePeriodCount,
      rows: averages.rows.isEmpty
          ? const []
          : averages.rows.take(averages.rows.length - 1).toList(),
    );

TrendsBreakdown _breakdown(List<TrendsBreakdownRow> rows) => TrendsBreakdown(
  sourceRevision: 1,
  period: DateTime.utc(2026, 10),
  kind: CategoryKind.expense,
  mode: AnalysisPeriodMode.month,
  preferences: (
    chart: settings.BreakdownChart.donut,
    level: settings.BreakdownLevel.categories,
    colours: settings.ChartColours.categoryColours,
  ),
  total: Decimal.fromInt(30),
  rows: rows,
);

TrendsBreakdownRow _row(String bucketID, String mainBucketID, bool isDirect) =>
    (
      bucketID: bucketID,
      mainBucketID: mainBucketID,
      isDirect: isDirect,
      name: bucketID,
      parentContext: null,
      savedHex: null,
      amount: Decimal.fromInt(1),
      sharePercent: Decimal.fromInt(100),
      formattedAmount: '-1.00',
      formattedShare: '100.0%',
      navigationTarget: null,
    );

CategoryPeriodAverage _average(
  String bucketID,
  String mainBucketID,
  bool isDirect,
  Decimal? mean,
) => CategoryPeriodAverage(
  bucketID: bucketID,
  mainBucketID: mainBucketID,
  isDirect: isDirect,
  numerator: Decimal.zero,
  mean: mean,
);
