import 'package:domain/domain.dart';
import 'package:spendwise/ledger/analysis/analysis_query_result.dart';
import 'package:spendwise/ledger/analysis/analysis_reads.dart';
import 'package:spendwise/ledger/analysis/breakdowns/category_breakdown.dart'
    as analysis;
import 'package:spendwise/ledger/analysis/breakdowns/scoped_trend.dart';
import 'package:spendwise/ledger/analysis/queries/category_breakdown_query.dart';
import 'package:spendwise/ledger/analysis/queries/compared_with_usual_query.dart';
import 'package:spendwise/ledger/analysis/queries/first_record_month_query.dart';
import 'package:spendwise/ledger/analysis/queries/month_completeness_query.dart';
import 'package:spendwise/ledger/analysis/queries/trends_period_query.dart';
import 'package:spendwise/ledger/analysis/summaries/month_spread.dart';
import 'package:spendwise/ledger/analysis/summaries/trends_period.dart';
import 'package:spendwise/settings/display_preferences.dart' as settings;
import 'package:spendwise/ui/common/base/section_state.dart';
import 'package:spendwise/ui/format/date_format.dart';
import 'package:spendwise/ui/format/money_format.dart';
import 'package:spendwise/ui/stats/trends/trends_average_comparison.dart';
import 'package:spendwise/ui/stats/trends/trends_body.dart';
import 'package:spendwise/ui/stats/trends/trends_breakdown.dart';
import 'package:spendwise/ui/stats/trends/trends_intent.dart';
import 'package:spendwise/ui/stats/trends/trends_tiles.dart';
import 'package:spendwise/ui/stats/trends/trends_tiles_projection.dart';
import 'package:spendwise/ui/stats/trends/trends_usual.dart';
import 'package:spendwise/ui/stats/trends/trends_whole_period.dart';

// MARK: - Constants
const _rangeSeparator = ' - ';
const _spentLabel = 'Spent';
const _earnedLabel = 'Earned';
const _noExpensesMessage = 'No expenses recorded';
const _noIncomeMessage = 'No income recorded';
const _pagePrevious = -1;
const _pageNext = 1;
const _fullSharePercent = 100;
const _nextCalendarPeriod = 1;
const _monthsInSpread = 12;
const _firstMonthOfYear = 1;
const _lastMonthOfYear = 12;

// MARK: - Projection
SectionState<TrendsBody> projectTrends({
  required AnalysisReads queries,
  required TrendsIntent intent,
  required DateTime today,
  required int ledgerRevision,
  required Map<String, TrendsCategory> categories,
  required TrendsBreakdownPreferences preferences,
}) {
  final currentMonth = monthSerial(today);
  final preflight = queries.read(
    MonthCompletenessQuery(month: monthStartOf(currentMonth)),
  );
  if (readinessOf([preflight], ledgerRevision) == SectionReadiness.failed) {
    return const SectionFailed();
  }
  if (preflight.value?.today != today) return const SectionLoading();
  final first = queries.read(const FirstRecordMonthQuery());
  final unready = unreadySectionOf<TrendsBody>([
    preflight,
    first,
  ], ledgerRevision);
  if (unready != null) return unready;

  final bounds = TrendsBounds.fromFirstRecord(first.value, currentMonth);
  final context = TrendsContext(currentMonth: currentMonth, bounds: bounds);
  final projection = _Projection(
    queries: queries,
    today: today,
    intent: intent,
    context: context,
    bounds: bounds,
    basis: intent.effective(context),
    reads: [preflight, first],
    firstRecordMonth: first.value,
    isEmpty: first.value == null,
    revision: ledgerRevision,
    categories: categories,
    preferences: preferences,
  );
  return switch (intent.mode) {
    TrendsMode.month => projection.months(),
    TrendsMode.year => projection.years(),
  };
}

// MARK: - Modes
class _Projection {
  const _Projection({
    required this.queries,
    required this.today,
    required this.intent,
    required this.context,
    required this.bounds,
    required this.basis,
    required this.reads,
    required this.firstRecordMonth,
    required this.isEmpty,
    required this.revision,
    required this.categories,
    required this.preferences,
  });

  final AnalysisReads queries;
  final DateTime today;
  final TrendsIntent intent;
  final TrendsContext context;
  final TrendsBounds bounds;
  final TrendsBasis basis;
  final List<AnalysisQueryResult<Object?>> reads;
  final DateTime? firstRecordMonth;
  final bool isEmpty;
  final int revision;
  final Map<String, TrendsCategory> categories;
  final TrendsBreakdownPreferences preferences;

  CategoryKind get _kind => switch (intent.kind) {
    TrendsKind.expense => CategoryKind.expense,
    TrendsKind.income => CategoryKind.income,
  };

  SectionState<TrendsBody> months() {
    final summary = queries.read(
      TrendsPeriodQuery(
        endPeriod: monthStartOf(basis.end),
        mode: AnalysisPeriodMode.month,
        kind: _kind,
        level: _level,
      ),
    );
    final usual = queries.read(
      ComparedWithUsualQuery(month: monthStartOf(basis.selected), kind: _kind),
    );
    final breakdown = _readBreakdown();
    final unready = unreadySectionOf<TrendsBody>([
      ...reads,
      summary,
      usual,
      breakdown,
    ], revision);
    if (unready != null) return unready;
    final value = summary.value;
    final usualValue = usual.value;
    if (value is! MonthTrendsPeriod || usualValue == null) {
      return const SectionFailed();
    }
    final current = monthStartOf(context.currentMonth);
    if (value.today != today || value.spread.currentMonth != current) {
      return const SectionLoading();
    }
    if (!_monthSummaryMatches(
      value,
      basis,
      monthStartOf(bounds.earliestMonthEnd),
      firstRecordMonth,
      _kind,
      _level,
    )) {
      return const SectionFailed();
    }

    final slots = value.spread.slots;
    final period = _periodRow(
      '${formatMonthLabel(slots.first.month)}$_rangeSeparator'
      '${formatMonthLabel(slots.last.month)}',
    );
    final index = basis.selected - (basis.end - (slots.length - 1));
    final selected = slots[index];
    final projected = _breakdown(breakdown.value, selected.total);
    if (projected == null) return const SectionFailed();
    final averageComparison = projectTrendsAverageComparison(
      breakdown: projected,
      averages: value.averages.rows,
      mode: intent.mode,
      kind: _kind,
    );
    if (averageComparison == null) return const SectionFailed();
    final bars = _bars(slots);
    final headline = _headline(
      formatMonthNameYear(selected.month),
      selected.total,
      selected.itemCount,
    );
    final usualBody = trendsUsual(
      usualValue,
      currentMonth: usualValue.selectedMonth == current,
    );
    final TrendsBody body;
    if (isEmpty) {
      body = TrendsEmptyBody(
        period: period,
        bounds: bounds,
        bars: bars,
        selectedIndex: index,
        headline: headline,
        usual: usualBody,
      );
    } else {
      body = TrendsReadyBody(
        period: period,
        bars: bars,
        breakdown: projected,
        selectedIndex: index,
        headline: headline,
        usual: usualBody,
        bounds: bounds,
        periodSummary: value,
        wholePeriod: _wholePeriod(value, period.rangeLabel),
        averageComparison: averageComparison,
        tiles: _tiles(),
      );
    }
    return SectionReady(body);
  }

  List<TrendsBar> _bars(List<MonthSlot> slots) {
    return [
      for (final slot in slots)
        TrendsBar(
          label: formatMonthInitial(slot.month),
          semanticLabel: formatMonthNameYear(slot.month),
          value: slot.total.toDouble(),
        ),
    ];
  }

  TrendsTiles _tiles() {
    final endMonth = trendsTilesEndMonth(
      mode: intent.mode,
      selected: basis.selected,
      currentMonth: context.currentMonth,
    );
    return projectTrendsTiles(
      queries: queries,
      endMonth: endMonth,
      revision: revision,
      categories: categories,
      today: today,
    );
  }

  TrendsWholePeriod _wholePeriod(TrendsPeriod summary, String rangeLabel) {
    return projectWholePeriod(
      summary,
      categories: categories,
      preferences: preferences,
      period: _selectedPeriod,
      mode: intent.mode,
      kind: _kind,
      revision: revision,
      rangeLabel: rangeLabel,
    );
  }

  bool _monthSummaryMatches(
    MonthTrendsPeriod summary,
    TrendsBasis basis,
    DateTime earliestMonthEnd,
    DateTime? firstRecordMonth,
    CategoryKind kind,
    analysis.BreakdownLevel level,
  ) {
    final slots = summary.spread.slots;
    final breakdown = summary.breakdown;
    final spreadTotal = slots.fold(
      Decimal.zero,
      (total, slot) => total + slot.total,
    );
    final endMonth = monthStartOf(basis.end);
    final startMonth = DateTime.utc(endMonth.year, _firstMonthOfYear);
    return slots.length == _monthsInSpread &&
        slots.first.month == startMonth &&
        endMonth.month == _lastMonthOfYear &&
        slots.last.month == endMonth &&
        (summary.highestMonth == null ||
            slots.contains(summary.highestMonth)) &&
        summary.averages.completePeriodCount <= slots.length &&
        _averagesMatchBreakdown(summary) &&
        summary.spread.endMonth == endMonth &&
        summary.spread.kind == kind &&
        summary.spread.earliestSpreadEndMonth == earliestMonthEnd &&
        summary.firstRecordMonth == firstRecordMonth &&
        breakdown.window ==
            DateRange(slots.first.window.start, slots.last.window.end) &&
        breakdown.kind == kind &&
        breakdown.level == level &&
        breakdown.total == spreadTotal;
  }

  bool _averagesMatchBreakdown(TrendsPeriod summary) {
    final rows = summary.breakdown.rows;
    final averages = summary.averages.rows;
    if (rows.length != averages.length) return false;
    for (var index = 0; index < rows.length; index++) {
      if (rows[index].bucketID != averages[index].bucketID ||
          rows[index].mainBucketID != averages[index].mainBucketID ||
          rows[index].isDirect != averages[index].isDirect) {
        return false;
      }
    }
    return true;
  }

  SectionState<TrendsBody> years() {
    final summary = queries.read(
      TrendsPeriodQuery(
        endPeriod: DateTime.utc(basis.end),
        mode: AnalysisPeriodMode.year,
        kind: _kind,
        level: _level,
      ),
    );
    final breakdown = _readBreakdown();
    final unready = unreadySectionOf<TrendsBody>([
      ...reads,
      summary,
      breakdown,
    ], revision);
    if (unready != null) return unready;
    final value = summary.value;
    if (value is! YearTrendsPeriod) return const SectionFailed();
    if (value.today != today ||
        value.spread.currentYear != yearOfMonth(context.currentMonth)) {
      return const SectionLoading();
    }
    if (!_yearSummaryMatches(value)) return const SectionFailed();

    final slots = value.spread.slots;
    final period = _periodRow(
      '${slots.first.year}$_rangeSeparator${slots.last.year}',
    );
    final index = basis.selected - (basis.end - (slots.length - 1));
    final selected = slots[index];
    final projected = _breakdown(breakdown.value, selected.total);
    if (projected == null) return const SectionFailed();
    final averageComparison = projectTrendsAverageComparison(
      breakdown: projected,
      averages: value.averages.rows,
      mode: intent.mode,
      kind: _kind,
    );
    if (averageComparison == null) return const SectionFailed();
    if (isEmpty) {
      return SectionReady(TrendsEmptyBody(period: period, bounds: bounds));
    }
    final bars = [
      for (final slot in slots)
        TrendsBar(
          label: '${slot.year}',
          semanticLabel: '${slot.year}',
          value: slot.total.toDouble(),
        ),
    ];
    final tiles = _tiles();
    final headline = _headline(
      '${selected.year}',
      selected.total,
      selected.itemCount,
    );
    return SectionReady(
      TrendsReadyBody(
        period: period,
        bars: bars,
        breakdown: projected,
        selectedIndex: index,
        headline: headline,
        usual: null,
        bounds: bounds,
        periodSummary: value,
        wholePeriod: _wholePeriod(value, period.rangeLabel),
        averageComparison: averageComparison,
        tiles: tiles,
      ),
    );
  }

  bool _yearSummaryMatches(YearTrendsPeriod summary) {
    final slots = summary.spread.slots;
    final spreadTotal = slots.fold(
      Decimal.zero,
      (total, slot) => total + slot.total,
    );
    final endYear = basis.end;
    return slots.length == 3 &&
        slots.first.year == endYear - 2 &&
        slots.last.year == endYear &&
        (summary.highestYear == null || slots.contains(summary.highestYear)) &&
        summary.averages.completePeriodCount <= slots.length &&
        _averagesMatchBreakdown(summary) &&
        summary.spread.endYear == endYear &&
        summary.spread.kind == _kind &&
        summary.spread.earliestSpreadEndYear == bounds.earliestYearEnd &&
        summary.firstRecordMonth == firstRecordMonth &&
        summary.breakdown.window ==
            DateRange(slots.first.window.start, slots.last.window.end) &&
        summary.breakdown.kind == _kind &&
        summary.breakdown.level == _level &&
        summary.breakdown.total == spreadTotal;
  }

  DateTime get _selectedPeriod => switch (intent.mode) {
    TrendsMode.month => monthStartOf(basis.selected),
    TrendsMode.year => DateTime.utc(basis.selected),
  };

  analysis.BreakdownLevel get _level => switch (preferences.level) {
    settings.BreakdownLevel.categories => analysis.BreakdownLevel.categories,
    settings.BreakdownLevel.subcategories =>
      analysis.BreakdownLevel.subcategories,
  };

  AnalysisQueryResult<analysis.PeriodBreakdown> _readBreakdown() {
    final mode = switch (intent.mode) {
      TrendsMode.month => AnalysisPeriodMode.month,
      TrendsMode.year => AnalysisPeriodMode.year,
    };
    return queries.read(
      CategoryBreakdownQuery(
        period: _selectedPeriod,
        mode: mode,
        kind: _kind,
        level: _level,
      ),
    );
  }

  TrendsBreakdown? _breakdown(analysis.PeriodBreakdown? value, Decimal total) {
    final period = _selectedPeriod;
    final end = switch (intent.mode) {
      TrendsMode.month => DateTime.utc(
        period.year,
        period.month + _nextCalendarPeriod,
      ),
      TrendsMode.year => DateTime.utc(period.year + _nextCalendarPeriod),
    };
    if (value == null ||
        value.window != DateRange(period, end) ||
        value.kind != _kind ||
        value.level != _level ||
        value.total != total) {
      return null;
    }
    final rowTotal = value.rows.fold(
      Decimal.zero,
      (sum, row) => sum + row.amount,
    );
    final shares = value.rows.fold(
      Decimal.zero,
      (sum, row) => sum + row.sharePercent,
    );
    final expectedShare = value.rows.isEmpty
        ? Decimal.zero
        : Decimal.fromInt(_fullSharePercent);
    if (rowTotal != total || shares != expectedShare) return null;
    if (value.rows.isEmpty) {
      return TrendsEmptyBreakdown(
        sourceRevision: revision,
        period: period,
        kind: _kind,
        mode: intent.mode,
        preferences: preferences,
      );
    }
    final rows = value.rows
        .map(
          (row) => projectBreakdownRow(
            row,
            categories: categories,
            period: period,
            mode: intent.mode,
            kind: _kind,
          ),
        )
        .toList();
    return TrendsBreakdown(
      sourceRevision: revision,
      period: period,
      kind: _kind,
      mode: intent.mode,
      preferences: preferences,
      total: total,
      rows: rows,
    );
  }

  TrendsPeriodRow _periodRow(String rangeLabel) {
    final grid = context.grid(intent.mode);
    final allowsEmptyNavigation = intent.mode == TrendsMode.month;
    return TrendsPeriodRow(
      rangeLabel: rangeLabel,
      previousEnabled:
          (allowsEmptyNavigation || !isEmpty) &&
          grid.canPage(basis.end, _pagePrevious),
      nextEnabled:
          (allowsEmptyNavigation || !isEmpty) &&
          grid.canPage(basis.end, _pageNext),
    );
  }

  TrendsHeadline _headline(String title, Decimal total, int itemCount) {
    final expense = intent.kind == TrendsKind.expense;
    final kind = expense ? AmountKind.expense : AmountKind.income;
    final sublabel = expense ? _spentLabel : _earnedLabel;
    if (itemCount == 0) {
      return TrendsHeadline(
        title: title,
        sublabel: sublabel,
        amountKind: kind,
        emptyMessage: expense ? _noExpensesMessage : _noIncomeMessage,
      );
    }
    return TrendsHeadline(
      title: title,
      sublabel: sublabel,
      amountKind: kind,
      amount: formatSignedMoney(total, kind: kind),
    );
  }
}
