import 'package:domain/domain.dart';
import 'package:spendwise/ledger/analysis/analysis_query_result.dart';
import 'package:spendwise/ledger/analysis/breakdowns/analysis_category_scope.dart';
import 'package:spendwise/ledger/analysis/breakdowns/category_breakdown.dart';
import 'package:spendwise/ledger/analysis/breakdowns/compared_with_usual.dart';
import 'package:spendwise/ledger/analysis/breakdowns/scoped_trend.dart';
import 'package:spendwise/ledger/analysis/budgets/budget_detail.dart';
import 'package:spendwise/ledger/analysis/budgets/budget_forecast.dart';
import 'package:spendwise/ledger/analysis/budgets/budget_overview.dart';
import 'package:spendwise/ledger/analysis/category_detail/category_detail.dart';
import 'package:spendwise/ledger/analysis/category_detail/category_detail_scope.dart';
import 'package:spendwise/ledger/analysis/insights/matched_day_insights.dart';
import 'package:spendwise/ledger/analysis/summaries/day_of_week_pattern.dart';
import 'package:spendwise/ledger/analysis/summaries/fixed_vs_flexible.dart';
import 'package:spendwise/ledger/analysis/summaries/month_pace.dart';
import 'package:spendwise/ledger/analysis/summaries/month_spread.dart';
import 'package:spendwise/ledger/analysis/summaries/period_summary.dart';
import 'package:spendwise/ledger/analysis/summaries/savings_rate.dart';
import 'package:spendwise/ledger/analysis/summaries/today_summary.dart';
import 'package:spendwise/ledger/analysis/summaries/trends_period.dart';
import 'package:spendwise/ledger/analysis/summaries/week_so_far.dart';
import 'package:spendwise/ledger/analysis/summaries/weeks.dart';
import 'package:spendwise/ledger/analysis/summaries/year_spread.dart';
import 'package:spendwise/ledger/analysis_queries_base.dart';
import 'package:spendwise/ledger/query_memo.dart';

// MARK: - Constants

const int _dayOfWeekMonthsBeforeEnd = 11;

// MARK: - Summaries

mixin AnalysisMixedReads on AnalysisQueriesBase {
  AnalysisQueryResult<TodaySummary> readToday() {
    return readMixed<TodaySummary>(
      'today',
      () =>
          todaySummary(ledger: ledger.state, items: cache.items, today: today),
    );
  }

  AnalysisQueryResult<PeriodSummary> readPeriod({
    required DateRange window,
    Set<String>? sourceIDs,
  }) {
    final start = startOfDayUtc(window.start);
    final end = startOfDayUtc(window.end);
    final scope = scopeIdentity(sourceIDs);
    return readMixed<PeriodSummary>(
      'period|${start.toIso8601String()}|${end.toIso8601String()}|$scope',
      () => periodSummary(
        ledger: ledger.state,
        items: cache.items,
        window: window,
        sourceIDs: sourceIDs,
      ),
    );
  }

  AnalysisQueryResult<List<WeekTotal>> readWeeks({
    required DateRange window,
    Set<String>? sourceIDs,
  }) {
    final start = startOfDayUtc(window.start);
    final end = startOfDayUtc(window.end);
    final scope = scopeIdentity(sourceIDs);
    return readMixed<List<WeekTotal>>(
      'weeks|${start.toIso8601String()}|${end.toIso8601String()}|$scope',
      () => weekTotals(
        ledger: ledger.state,
        items: cache.items,
        window: window,
        sourceIDs: sourceIDs,
      ),
    );
  }

  // MARK: - Spreads

  AnalysisQueryResult<MonthSpread> readMonthSpread({
    required DateTime endMonth,
    required CategoryKind kind,
  }) {
    final anchor = monthWindow(endMonth).start;
    return readMixed<MonthSpread>(
      'month-spread|${anchor.toIso8601String()}|${kind.name}',
      () {
        if (anchor.isAfter(monthWindow(today).start)) {
          throw ArgumentError.value(
            endMonth,
            'endMonth',
            'Month is in the future.',
          );
        }
        return monthSpread(
          items: cache.items,
          endMonth: anchor,
          kind: kind,
          firstRecordMonth: firstRecordMonth(ledger.state),
          today: today,
        );
      },
    );
  }

  AnalysisQueryResult<SavingsRate> readSavingsRate({
    required DateTime endMonth,
  }) {
    final anchor = monthWindow(endMonth).start;
    return readMixed<SavingsRate>(
      'savings-rate|${anchor.toIso8601String()}',
      () => savingsRate(
        items: cache.items,
        endMonth: anchor,
        firstRecordMonth: firstRecordMonth(ledger.state),
        today: today,
      ),
    );
  }

  AnalysisQueryResult<FixedVsFlexible> readFixedVsFlexible({
    required DateTime endMonth,
  }) {
    final anchor = monthWindow(endMonth).start;
    return readMixed<FixedVsFlexible>(
      'fixed-vs-flexible|${anchor.toIso8601String()}',
      () => fixedVsFlexible(
        items: cache.items,
        state: ledger.state,
        endMonth: anchor,
        today: today,
      ),
    );
  }

  AnalysisQueryResult<DayOfWeekPattern> readDayOfWeekPattern({
    required DateTime endMonth,
  }) {
    final anchor = monthWindow(endMonth).start;
    final window = DateRange(
      DateTime.utc(anchor.year, anchor.month - _dayOfWeekMonthsBeforeEnd),
      monthWindow(anchor).end,
    );
    return readMixed<DayOfWeekPattern>(
      'day-of-week-pattern|${anchor.toIso8601String()}',
      () => dayOfWeekPattern(
        items: cache.items,
        ledger: ledger.state,
        window: window,
        today: today,
      ),
    );
  }

  AnalysisQueryResult<YearSpread> readYearSpread({
    required int endYear,
    required CategoryKind kind,
  }) {
    return readMixed<YearSpread>('year-spread|$endYear|${kind.name}', () {
      final currentYear = startOfDayUtc(today).year;
      if (endYear > currentYear) {
        throw ArgumentError.value(endYear, 'endYear', 'Year is in the future.');
      }
      return yearSpread(
        items: cache.items,
        endYear: endYear,
        kind: kind,
        firstRecordMonth: firstRecordMonth(ledger.state),
        today: today,
      );
    });
  }

  AnalysisQueryResult<TrendsPeriod> readTrendsPeriod({
    required DateTime endPeriod,
    required AnalysisPeriodMode mode,
    required CategoryKind kind,
    required BreakdownLevel level,
  }) {
    final anchor = switch (mode) {
      AnalysisPeriodMode.month => monthWindow(endPeriod).start,
      AnalysisPeriodMode.year => DateTime.utc(endPeriod.year),
    };
    final identity =
        'trends-period|${mode.name}|${anchor.toIso8601String()}|'
        '${kind.name}|${level.name}';
    return readMixed<TrendsPeriod>(identity, () {
      _rejectFutureTrendsPeriod(mode, anchor);
      return _calculateTrendsPeriod(mode, anchor, kind, level);
    });
  }

  void _rejectFutureTrendsPeriod(AnalysisPeriodMode mode, DateTime anchor) {
    if (mode != AnalysisPeriodMode.year || anchor.year <= today.year) return;
    throw ArgumentError.value(anchor, 'endPeriod', 'Period is in the future.');
  }

  TrendsPeriod _calculateTrendsPeriod(
    AnalysisPeriodMode mode,
    DateTime anchor,
    CategoryKind kind,
    BreakdownLevel level,
  ) {
    return switch (mode) {
      AnalysisPeriodMode.month => trendsPeriod(
        items: cache.items,
        state: ledger.state,
        endMonth: anchor,
        kind: kind,
        level: level,
        today: today,
      ),
      AnalysisPeriodMode.year => yearTrendsPeriod(
        items: cache.items,
        state: ledger.state,
        endYear: anchor.year,
        kind: kind,
        level: level,
        today: today,
      ),
    };
  }

  // MARK: - Breakdowns

  AnalysisQueryResult<PeriodBreakdown> readCategoryBreakdown({
    required DateTime period,
    required AnalysisPeriodMode mode,
    required CategoryKind kind,
    required BreakdownLevel level,
  }) {
    final day = startOfDayUtc(period);
    final window = switch (mode) {
      AnalysisPeriodMode.month => monthWindow(day),
      AnalysisPeriodMode.year => DateRange(
        DateTime.utc(day.year, 1, 1),
        DateTime.utc(day.year + 1, 1, 1),
      ),
    };
    return readMixed<PeriodBreakdown>(
      'breakdown|${mode.name}|${window.start.toIso8601String()}|'
      '${kind.name}|${level.name}',
      () => categoryBreakdown(
        items: cache.items,
        state: ledger.state,
        window: window,
        kind: kind,
        level: level,
      ),
    );
  }

  AnalysisQueryResult<ScopedTrend> readScopedTrend({
    required DateTime period,
    required AnalysisPeriodMode mode,
    required CategoryKind kind,
    required String? mainBucketID,
    required AnalysisCategoryScope scope,
  }) {
    final day = startOfDayUtc(period);
    final anchor = scopedTrendAnchor(day, mode);
    final main = normalizedOptionalID(mainBucketID);
    final mainIdentity = main == null ? 'uncategorized' : 'bucket:$main';
    final scopeIdentity = switch (scope) {
      AllCategoryScope() => 'all',
      DirectCategoryScope() => 'direct',
      SubCategoryScope(:final subID) => 'sub:$subID',
    };
    return readMixed<ScopedTrend>(
      'scoped-trend|${mode.name}|${anchor.toIso8601String()}|'
      '${kind.name}|$mainIdentity|$scopeIdentity',
      () => scopedTrend(
        mainBucketID: main,
        scope: scope,
        kind: kind,
        period: day,
        mode: mode,
        today: today,
        state: ledger.state,
        items: cache.items,
      ),
    );
  }

  AnalysisQueryResult<ComparedWithUsual> readComparedWithUsual({
    required DateTime month,
    required CategoryKind kind,
  }) {
    final anchor = monthWindow(month).start;
    return readMixed<ComparedWithUsual>(
      'compared-with-usual|${anchor.toIso8601String()}|${kind.name}',
      () {
        return comparedWithUsual(
          items: cache.items,
          selectedMonth: anchor,
          kind: kind,
          firstRecordMonth: firstRecordMonth(ledger.state),
          today: today,
        );
      },
    );
  }

  // MARK: - Insights

  AnalysisQueryResult<MatchedDayInsights> readMatchedDayInsights() {
    return readMixed<MatchedDayInsights>(
      'matched-day-insights',
      () => matchedDayInsights(
        items: cache.items,
        state: ledger.state,
        firstRecordMonth: firstRecordMonth(ledger.state),
        today: today,
        rules: rules,
      ),
    );
  }

  AnalysisQueryResult<MatchedDayInsights> readCategoryMovers() {
    return readMixed<MatchedDayInsights>(
      'category-movers',
      () => categoryMovers(
        items: cache.items,
        state: ledger.state,
        firstRecordMonth: firstRecordMonth(ledger.state),
        today: today,
        rules: rules,
      ),
    );
  }

  AnalysisQueryResult<WeekSoFar> readWeekSoFar() {
    return readMixed<WeekSoFar>(
      'week-so-far',
      () => weekSoFar(
        items: cache.items,
        firstRecordMonth: firstRecordMonth(ledger.state),
        today: today,
        rules: rules,
      ),
    );
  }

  AnalysisQueryResult<MonthPace> readMonthPace() {
    return readMixed<MonthPace>(
      'month-pace',
      () => monthPace(
        items: cache.items,
        firstRecordMonth: firstRecordMonth(ledger.state),
        today: today,
      ),
    );
  }

  // MARK: - Budgets

  AnalysisQueryResult<BudgetsOverview> readBudgets({required DateTime month}) {
    final anchor = monthWindow(month).start;
    return readMixed<BudgetsOverview>(
      'budgets|${anchor.toIso8601String()}',
      () => budgetsOverview(
        state: ledger.state,
        items: cache.items,
        month: YearMonth(anchor.year, anchor.month),
        today: today,
      ),
    );
  }

  AnalysisQueryResult<BudgetForecasts> readBudgetForecasts() {
    return readMixed<BudgetForecasts>(
      'budget-forecasts',
      () => budgetForecasts(
        state: ledger.state,
        items: cache.items,
        firstRecordMonth: firstRecordMonth(ledger.state),
        today: today,
      ),
    );
  }

  AnalysisQueryResult<BudgetDetail> readBudgetDetail({
    required String budgetID,
    required DateTime displayedYear,
    required DateTime selectedMonth,
  }) {
    final id = normalizedID(budgetID);
    final year = startOfDayUtc(displayedYear).year;
    final anchor = monthWindow(selectedMonth).start;
    return readMixed<BudgetDetail>(
      'budget-detail|$id|$year|${anchor.toIso8601String()}',
      () => budgetDetail(
        state: ledger.state,
        items: cache.items,
        budgetID: id,
        displayedYear: year,
        selectedMonth: YearMonth(anchor.year, anchor.month),
        today: today,
      ),
    );
  }

  AnalysisQueryResult<CategoryDetailPeriod> readCategoryDetailPeriod({
    required String mainID,
    required CategoryKind kind,
    required AnalysisCategoryScope scope,
    required DateTime period,
    required AnalysisPeriodMode mode,
  }) {
    final resolved = CategoryDetailScope(
      state: ledger.state,
      mainID: mainID,
      scope: scope,
    );
    final anchor = categoryDetailWindow(period, mode).start;
    final identity =
        'category-detail-period|${resolved.identity}|${kind.name}|'
        '${mode.name}|${anchor.toIso8601String()}';
    return readMixed<CategoryDetailPeriod>(
      identity,
      () => categoryDetailPeriod(
        state: ledger.state,
        items: cache.items,
        mainID: resolved.mainID,
        kind: kind,
        scope: resolved.scope,
        period: anchor,
        mode: mode,
      ),
    );
  }

  AnalysisQueryResult<CategoryDetailSpread> readCategoryDetailSpread({
    required String mainID,
    required CategoryKind kind,
    required AnalysisCategoryScope scope,
    required DateTime endPeriod,
    required AnalysisPeriodMode mode,
    required DateTime? selectedPeriod,
  }) {
    final resolved = CategoryDetailScope(
      state: ledger.state,
      mainID: mainID,
      scope: scope,
    );
    final anchor = categoryDetailWindow(endPeriod, mode).start;
    final selected = selectedPeriod == null
        ? null
        : categoryDetailWindow(selectedPeriod, mode).start;
    final identity =
        'category-detail-spread|${resolved.identity}|${kind.name}|'
        '${mode.name}|${anchor.toIso8601String()}|${selected?.toIso8601String()}';
    return readMixed<CategoryDetailSpread>(
      identity,
      () => categoryDetailSpread(
        state: ledger.state,
        items: cache.items,
        mainID: resolved.mainID,
        kind: kind,
        scope: resolved.scope,
        endPeriod: anchor,
        mode: mode,
        selectedPeriod: selected,
        today: today,
      ),
    );
  }
}
