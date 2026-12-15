import 'package:analysis/breakdowns/analysis_category_scope.dart';
import 'package:analysis/breakdowns/scoped_trend.dart';
import 'package:analysis/category_detail/category_detail_page.dart';
import 'package:analysis/queries/category_detail_page_query.dart';
import 'package:analysis/trends/trends_calendar.dart';
import 'package:analysis/trends/trends_intent.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';

import 'category_detail_queries_test.dart' show addExpense, seed;
import 'category_detail_test.dart' show childID, emptyID, mainID, today;
import 'support/evaluate.dart';

TrendsIntent _trend({
  AnalysisPeriodMode mode = AnalysisPeriodMode.month,
  DateTime? selected,
}) {
  final period = selected ?? today;
  final serial = mode == AnalysisPeriodMode.year
      ? period.year
      : monthSerial(period);
  return TrendsIntent(
    kind: CategoryKind.expense,
    mode: mode,
    spreadEnd: serial,
    selected: serial,
    rememberedMonth: period.month,
    followsCurrent: false,
  );
}

CategoryDetailPageQuery _query({
  String main = mainID,
  AnalysisCategoryScope scope = const AllCategoryScope(),
  DateTime? period,
  AnalysisPeriodMode periodMode = AnalysisPeriodMode.month,
  TrendsIntent? trend,
}) {
  return CategoryDetailPageQuery(
    mainID: main,
    scope: scope,
    period: period ?? today,
    periodMode: periodMode,
    trend: trend ?? _trend(),
  );
}

CategoryDetailPage _page(LedgerState state, [CategoryDetailPageQuery? query]) {
  return evaluate(query ?? _query(), state, today: today);
}

void main() {
  test('the incoming period and the trend come from one evaluation', () {
    final state = seed();
    addExpense(state, 10);

    final page = _page(state);

    expect(page.today, today);
    expect(page.period.totals.scopeTotal, Decimal.fromInt(10));
    expect(page.spread.slots, hasLength(12));
    expect(page.spread.selection?.total, Decimal.fromInt(10));
    expect(page.selectedPeriod, DateTime.utc(2026, 10));
    expect(page.selectedIndex, 9);
  });

  test('paging the trend leaves the incoming period fixed', () {
    final state = seed();
    addExpense(state, 10);
    addExpense(state, 20, date: DateTime.utc(2025, 10, 5));
    final context = _page(state).context;
    final paged = _trend().pagedPrevious(context);

    final page = _page(state, _query(trend: paged));

    expect(page.period.window.start, DateTime.utc(2026, 10));
    expect(page.period.totals.scopeTotal, Decimal.fromInt(10));
    expect(page.selectedPeriod, DateTime.utc(2025, 10));
    expect(page.spread.selection?.total, Decimal.fromInt(20));
  });

  test('the trend follows the effective scope of the incoming period', () {
    final state = seed();
    addExpense(state, 10);

    final page = _page(state, _query(scope: SubCategoryScope(emptyID)));

    expect(page.period.scope, page.spread.scope);
    expect(page.spread.scope, isNot(isA<SubCategoryScope>()));
  });

  test('a child scope trends only the child', () {
    final state = seed();
    addExpense(state, 10);
    addExpense(state, 20, bucket: mainID);

    final page = _page(state, _query(scope: SubCategoryScope(childID)));

    expect(page.spread.scope, SubCategoryScope(childID));
    expect(page.spread.selection?.total, Decimal.fromInt(10));
  });

  group('bounds', () {
    test('an empty scope pages back no further than the current year', () {
      final page = _page(seed());

      expect(page.context.bounds!.earliestYearEnd, today.year);
      expect(page.context.bounds!.earliestMonthEnd, monthSerial(today));
    });

    test('the first record in the scope sets the earliest year page', () {
      final state = seed();
      addExpense(state, 10, date: DateTime.utc(2018, 2, 3));

      final page = _page(state);

      expect(page.context.bounds!.earliestYearEnd - 2, lessThanOrEqualTo(2018));
      expect(page.period.firstRecord, DateTime.utc(2018, 2, 3));
    });
  });

  test('year mode trends three years and a year-range incoming period', () {
    final state = seed();
    addExpense(state, 10);

    final page = _page(
      state,
      _query(
        periodMode: AnalysisPeriodMode.year,
        trend: _trend(mode: AnalysisPeriodMode.year),
      ),
    );

    expect(page.spread.mode, AnalysisPeriodMode.year);
    expect(page.spread.slots, hasLength(3));
    expect(page.selectedPeriod, DateTime.utc(2026));
    expect(page.selectedIndex, 2);
    expect(page.period.mode, AnalysisPeriodMode.year);
  });

  test('queries with the same inputs are equal and normalize the main ID', () {
    final same = _query();

    expect(same, _query(main: mainID.toUpperCase()));
    expect(same, isNot(_query(trend: _trend(selected: DateTime.utc(2026, 3)))));
    expect(same, isNot(_query(scope: const DirectCategoryScope())));
    expect(same, isNot(_query(period: DateTime.utc(2026, 9))));
  });
}
