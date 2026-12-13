part of 'analysis_queries.dart';

// MARK: - Constants

const int _dayOfWeekMonthsBeforeEnd = 11;

// MARK: - Summaries

mixin _AnalysisMixedReads on AnalysisQueriesBase {
  AnalysisQueryResult<TodaySummary> readToday() {
    return _readMixed<TodaySummary>(
      'today',
      () => todaySummary(
        ledger: _ledger.state,
        items: _cache.items,
        today: _today,
      ),
    );
  }

  AnalysisQueryResult<PeriodSummary> readPeriod({
    required DateRange window,
    Set<String>? sourceIDs,
  }) {
    final start = startOfDayUtc(window.start);
    final end = startOfDayUtc(window.end);
    final scope = _scopeIdentity(sourceIDs);
    return _readMixed<PeriodSummary>(
      'period|${start.toIso8601String()}|${end.toIso8601String()}|$scope',
      () => periodSummary(
        ledger: _ledger.state,
        items: _cache.items,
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
    final scope = _scopeIdentity(sourceIDs);
    return _readMixed<List<WeekTotal>>(
      'weeks|${start.toIso8601String()}|${end.toIso8601String()}|$scope',
      () => weekTotals(
        ledger: _ledger.state,
        items: _cache.items,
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
    return _readMixed<MonthSpread>(
      'month-spread|${anchor.toIso8601String()}|${kind.name}',
      () {
        if (anchor.isAfter(monthWindow(_today).start)) {
          throw ArgumentError.value(
            endMonth,
            'endMonth',
            'Month is in the future.',
          );
        }
        return monthSpread(
          items: _cache.items,
          endMonth: anchor,
          kind: kind,
          firstRecordMonth: firstRecordMonth(_ledger.state),
          today: _today,
        );
      },
    );
  }

  AnalysisQueryResult<SavingsRate> readSavingsRate({
    required DateTime endMonth,
  }) {
    final anchor = monthWindow(endMonth).start;
    return _readMixed<SavingsRate>(
      'savings-rate|${anchor.toIso8601String()}',
      () => savingsRate(
        items: _cache.items,
        endMonth: anchor,
        firstRecordMonth: firstRecordMonth(_ledger.state),
        today: _today,
      ),
    );
  }

  AnalysisQueryResult<FixedVsFlexible> readFixedVsFlexible({
    required DateTime endMonth,
  }) {
    final anchor = monthWindow(endMonth).start;
    return _readMixed<FixedVsFlexible>(
      'fixed-vs-flexible|${anchor.toIso8601String()}',
      () => fixedVsFlexible(
        items: _cache.items,
        state: _ledger.state,
        endMonth: anchor,
        today: _today,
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
    return _readMixed<DayOfWeekPattern>(
      'day-of-week-pattern|${anchor.toIso8601String()}',
      () => dayOfWeekPattern(
        items: _cache.items,
        ledger: _ledger.state,
        window: window,
        today: _today,
      ),
    );
  }

  AnalysisQueryResult<YearSpread> readYearSpread({
    required int endYear,
    required CategoryKind kind,
  }) {
    return _readMixed<YearSpread>('year-spread|$endYear|${kind.name}', () {
      final currentYear = startOfDayUtc(_today).year;
      if (endYear > currentYear) {
        throw ArgumentError.value(endYear, 'endYear', 'Year is in the future.');
      }
      return yearSpread(
        items: _cache.items,
        endYear: endYear,
        kind: kind,
        firstRecordMonth: firstRecordMonth(_ledger.state),
        today: _today,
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
    return _readMixed<TrendsPeriod>(identity, () {
      _rejectFutureTrendsPeriod(mode, anchor);
      return _calculateTrendsPeriod(mode, anchor, kind, level);
    });
  }

  void _rejectFutureTrendsPeriod(AnalysisPeriodMode mode, DateTime anchor) {
    if (mode != AnalysisPeriodMode.year || anchor.year <= _today.year) return;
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
        items: _cache.items,
        state: _ledger.state,
        endMonth: anchor,
        kind: kind,
        level: level,
        today: _today,
      ),
      AnalysisPeriodMode.year => yearTrendsPeriod(
        items: _cache.items,
        state: _ledger.state,
        endYear: anchor.year,
        kind: kind,
        level: level,
        today: _today,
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
    return _readMixed<PeriodBreakdown>(
      'breakdown|${mode.name}|${window.start.toIso8601String()}|'
      '${kind.name}|${level.name}',
      () => categoryBreakdown(
        items: _cache.items,
        state: _ledger.state,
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
    return _readMixed<ScopedTrend>(
      'scoped-trend|${mode.name}|${anchor.toIso8601String()}|'
      '${kind.name}|$mainIdentity|$scopeIdentity',
      () => scopedTrend(
        mainBucketID: main,
        scope: scope,
        kind: kind,
        period: day,
        mode: mode,
        today: _today,
        state: _ledger.state,
        items: _cache.items,
      ),
    );
  }

  AnalysisQueryResult<ComparedWithUsual> readComparedWithUsual({
    required DateTime month,
    required CategoryKind kind,
  }) {
    final anchor = monthWindow(month).start;
    return _readMixed<ComparedWithUsual>(
      'compared-with-usual|${anchor.toIso8601String()}|${kind.name}',
      () {
        return comparedWithUsual(
          items: _cache.items,
          selectedMonth: anchor,
          kind: kind,
          firstRecordMonth: firstRecordMonth(_ledger.state),
          today: _today,
        );
      },
    );
  }

  // MARK: - Insights

  AnalysisQueryResult<MatchedDayInsights> readMatchedDayInsights() {
    return _readMixed<MatchedDayInsights>(
      'matched-day-insights',
      () => matchedDayInsights(
        items: _cache.items,
        state: _ledger.state,
        firstRecordMonth: firstRecordMonth(_ledger.state),
        today: _today,
        rules: _rules,
      ),
    );
  }

  AnalysisQueryResult<MatchedDayInsights> readCategoryMovers() {
    return _readMixed<MatchedDayInsights>(
      'category-movers',
      () => categoryMovers(
        items: _cache.items,
        state: _ledger.state,
        firstRecordMonth: firstRecordMonth(_ledger.state),
        today: _today,
        rules: _rules,
      ),
    );
  }

  AnalysisQueryResult<WeekSoFar> readWeekSoFar() {
    return _readMixed<WeekSoFar>(
      'week-so-far',
      () => weekSoFar(
        items: _cache.items,
        firstRecordMonth: firstRecordMonth(_ledger.state),
        today: _today,
        rules: _rules,
      ),
    );
  }

  AnalysisQueryResult<MonthPace> readMonthPace() {
    return _readMixed<MonthPace>(
      'month-pace',
      () => monthPace(
        items: _cache.items,
        firstRecordMonth: firstRecordMonth(_ledger.state),
        today: _today,
      ),
    );
  }

  // MARK: - Budgets

  AnalysisQueryResult<BudgetsOverview> readBudgets({required DateTime month}) {
    final anchor = monthWindow(month).start;
    return _readMixed<BudgetsOverview>(
      'budgets|${anchor.toIso8601String()}',
      () => budgetsOverview(
        state: _ledger.state,
        items: _cache.items,
        month: YearMonth(anchor.year, anchor.month),
        today: _today,
      ),
    );
  }

  AnalysisQueryResult<BudgetForecasts> readBudgetForecasts() {
    return _readMixed<BudgetForecasts>(
      'budget-forecasts',
      () => budgetForecasts(
        state: _ledger.state,
        items: _cache.items,
        firstRecordMonth: firstRecordMonth(_ledger.state),
        today: _today,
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
    return _readMixed<BudgetDetail>(
      'budget-detail|$id|$year|${anchor.toIso8601String()}',
      () => budgetDetail(
        state: _ledger.state,
        items: _cache.items,
        budgetID: id,
        displayedYear: year,
        selectedMonth: YearMonth(anchor.year, anchor.month),
        today: _today,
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
      state: _ledger.state,
      mainID: mainID,
      scope: scope,
    );
    final anchor = categoryDetailWindow(period, mode).start;
    final identity =
        'category-detail-period|${resolved.identity}|${kind.name}|'
        '${mode.name}|${anchor.toIso8601String()}';
    return _readMixed<CategoryDetailPeriod>(
      identity,
      () => categoryDetailPeriod(
        state: _ledger.state,
        items: _cache.items,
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
      state: _ledger.state,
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
    return _readMixed<CategoryDetailSpread>(
      identity,
      () => categoryDetailSpread(
        state: _ledger.state,
        items: _cache.items,
        mainID: resolved.mainID,
        kind: kind,
        scope: resolved.scope,
        endPeriod: anchor,
        mode: mode,
        selectedPeriod: selected,
        today: _today,
      ),
    );
  }
}
