import 'package:analysis/breakdowns/category_breakdown.dart' as analysis;
import 'package:analysis/breakdowns/scoped_trend.dart';
import 'package:analysis/read_models/classification.dart';
import 'package:analysis/summaries/trends_page.dart';
import 'package:analysis/trends/trends_intent.dart';
import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/settings/breakdown_preferences.dart' as settings;
import 'package:spendwise/settings/chart_colours.dart' as settings;
import 'package:spendwise/ui/common/base/section_state.dart';
import 'package:spendwise/ui/stats/trends/trends_body.dart';
import 'package:spendwise/ui/stats/trends/trends_mapping.dart';
import 'package:spendwise/ui/stats/trends/trends_month_mapping.dart';
import 'package:spendwise/ui/stats/trends/trends_tiles.dart';
import 'package:spendwise/ui/stats/trends/trends_year_mapping.dart';

import 'trends_test_support.dart';

final _today = DateTime.utc(2026, 10, 15);

const _noTiles = TrendsTiles(
  categoryMovers: SectionLoading(),
  fixedVsFlexible: SectionLoading(),
  savingsRate: SectionLoading(),
  dayOfWeek: SectionLoading(),
);

class _Fixture {
  new(this.page, this.mapping, this.tileReads);

  final TrendsPage page;
  final TrendsMapping mapping;
  final List<int> tileReads;
}

_Fixture _fixture(Ledger ledger, {AnalysisPeriodMode? mode}) {
  final initial = TrendsIntent.initial(_today);
  final first = _page(ledger, initial);
  final intent = mode == AnalysisPeriodMode.year
      ? initial.withMode(AnalysisPeriodMode.year, first.context)
      : initial;
  final page = _page(ledger, intent);
  final tileReads = <int>[];
  final mapping = TrendsMapping(
    page: page,
    intent: intent,
    categories: const {},
    preferences: (
      chart: settings.BreakdownChart.donut,
      level: settings.BreakdownLevel.categories,
      colours: settings.ChartColours.categoryColours,
    ),
    revision: 1,
    readTiles: () {
      tileReads.add(1);
      return _noTiles;
    },
  );
  return _Fixture(page, mapping, tileReads);
}

TrendsPage _page(Ledger ledger, TrendsIntent intent) {
  return trendsPage(
    items: analysisItems(ledger.state),
    state: ledger.state,
    intent: intent,
    level: analysis.BreakdownLevel.categories,
    today: _today,
  );
}

Ledger _populated() {
  final ledger = emptyTrendsLedger();
  addTrendsEntry(ledger, '-40', DateTime.utc(2026, 7, 4));
  addTrendsEntry(ledger, '-25', DateTime.utc(2026, 10, 2));
  return ledger;
}

void main() {
  test('a month page maps to labels and amounts and reads tiles once', () {
    final fixture = _fixture(_populated());
    final page = fixture.page as MonthTrendsPage;

    final body = mapMonthPage(fixture.mapping, page).valueOrNull;

    expect(body, isA<TrendsReadyBody>());
    final ready = body! as TrendsReadyBody;
    expect(ready.period.rangeLabel, 'Jan 2026 - Dec 2026');
    expect(ready.bars, hasLength(12));
    expect(ready.selectedIndex, page.selectedIndex);
    expect(ready.headline.title, 'October 2026');
    expect(ready.headline.amount, isNotNull);
    expect(ready.breakdown.rows, isNotEmpty);
    expect(ready.usual, isNotNull);
    expect(fixture.tileReads, hasLength(1));
  });

  test('a month page of an empty ledger keeps its slots and reads no tile', () {
    final fixture = _fixture(emptyTrendsLedger());
    final page = fixture.page as MonthTrendsPage;

    final body = mapMonthPage(fixture.mapping, page).valueOrNull;

    expect(body, isA<TrendsEmptyBody>());
    final empty = body! as TrendsEmptyBody;
    expect(empty.bars, hasLength(12));
    expect(empty.headline?.emptyMessage, 'No expenses recorded');
    expect(empty.period.previousEnabled, isTrue);
    expect(fixture.tileReads, isEmpty);
  });

  test('a year page maps its three years and reads tiles once', () {
    final fixture = _fixture(_populated(), mode: AnalysisPeriodMode.year);
    final page = fixture.page as YearTrendsPage;

    final body = mapYearPage(fixture.mapping, page).valueOrNull;

    expect(body, isA<TrendsReadyBody>());
    final ready = body! as TrendsReadyBody;
    expect(ready.period.rangeLabel, '2024 - 2026');
    expect(ready.bars.map((bar) => bar.label), ['2024', '2025', '2026']);
    expect(ready.usual, isNull);
    expect(fixture.tileReads, hasLength(1));
  });

  test('a year page of an empty ledger has a disabled period row', () {
    final fixture = _fixture(
      emptyTrendsLedger(),
      mode: AnalysisPeriodMode.year,
    );
    final page = fixture.page as YearTrendsPage;

    final body = mapYearPage(fixture.mapping, page).valueOrNull;

    expect(body, isA<TrendsEmptyBody>());
    final empty = body! as TrendsEmptyBody;
    expect(empty.bars, isNull);
    expect(empty.period.previousEnabled, isFalse);
    expect(empty.period.nextEnabled, isFalse);
    expect(fixture.tileReads, isEmpty);
  });

  test('an income page words its headline as earned', () {
    final ledger = _populated();
    final initial = TrendsIntent.initial(_today);
    final first = _page(ledger, initial);
    final intent = initial.withKind(CategoryKind.income, first.context);
    final page = _page(ledger, intent);
    final mapping = TrendsMapping(
      page: page,
      intent: intent,
      categories: const {},
      preferences: (
        chart: settings.BreakdownChart.donut,
        level: settings.BreakdownLevel.categories,
        colours: settings.ChartColours.categoryColours,
      ),
      revision: 1,
      readTiles: () => _noTiles,
    );

    final headline = mapping.headline('October 2026', Decimal.zero, 0);

    expect(headline.sublabel, 'Earned');
    expect(headline.emptyMessage, 'No income recorded');
  });
}
