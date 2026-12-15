import 'package:analysis/breakdowns/category_breakdown.dart';
import 'package:analysis/breakdowns/compared_with_usual.dart';
import 'package:analysis/breakdowns/scoped_trend.dart';
import 'package:analysis/category_detail/category_detail_scope.dart';
import 'package:analysis/read_models/analysis_item.dart';
import 'package:analysis/read_models/first_record_month.dart';
import 'package:analysis/summaries/trends_period.dart';
import 'package:analysis/trends/trends_calendar.dart';
import 'package:analysis/trends/trends_intent.dart';
import 'package:domain/domain.dart';
import 'package:meta/meta.dart';

/// Everything the Trends page reads for one intent, evaluated against one
/// ledger snapshot: the effective basis and bounds, the spread with its
/// whole-period summary, the selected period's breakdown and, in month mode,
/// the comparison with the usual month. It carries domain values only.
@immutable
sealed class TrendsPage {
  const TrendsPage({
    required this.today,
    required this.currentMonth,
    required this.firstRecordMonth,
    required this.bounds,
    required this.basis,
    required this.selectedPeriod,
    required this.selectedBreakdown,
  });

  final DateTime today;

  /// The month serial of [today].
  final int currentMonth;

  final DateTime? firstRecordMonth;

  final TrendsBounds bounds;

  final TrendsBasis basis;

  /// The start of the selected month or year.
  final DateTime selectedPeriod;

  final PeriodBreakdown selectedBreakdown;

  TrendsPeriod get period;

  int get slotCount;

  bool get isEmptyLedger => firstRecordMonth == null;

  TrendsContext get context =>
      TrendsContext(currentMonth: currentMonth, bounds: bounds);

  /// The index of the selected period among the spread's slots.
  int get selectedIndex => basis.selected - (basis.end - (slotCount - 1));
}

final class MonthTrendsPage extends TrendsPage {
  const MonthTrendsPage({
    required super.today,
    required super.currentMonth,
    required super.firstRecordMonth,
    required super.bounds,
    required super.basis,
    required super.selectedPeriod,
    required super.selectedBreakdown,
    required this.period,
    required this.usual,
  });

  @override
  final MonthTrendsPeriod period;

  final ComparedWithUsual usual;

  @override
  int get slotCount => period.spread.slots.length;
}

final class YearTrendsPage extends TrendsPage {
  const YearTrendsPage({
    required super.today,
    required super.currentMonth,
    required super.firstRecordMonth,
    required super.bounds,
    required super.basis,
    required super.selectedPeriod,
    required super.selectedBreakdown,
    required this.period,
  });

  @override
  final YearTrendsPeriod period;

  @override
  int get slotCount => period.spread.slots.length;
}

TrendsPage trendsPage({
  required Iterable<AnalysisItem> items,
  required LedgerView state,
  required TrendsIntent intent,
  required BreakdownLevel level,
  required DateTime today,
}) {
  final day = startOfDayUtc(today);
  final currentMonth = monthSerial(day);
  final first = firstRecordMonth(state);
  final bounds = TrendsBounds.fromFirstRecord(first, currentMonth);
  final basis = intent.effective(
    TrendsContext(currentMonth: currentMonth, bounds: bounds),
  );
  final mode = intent.mode;
  final selectedPeriod = switch (mode) {
    AnalysisPeriodMode.month => monthStartOf(basis.selected),
    AnalysisPeriodMode.year => DateTime.utc(basis.selected),
  };
  final breakdown = categoryBreakdown(
    items: items,
    state: state,
    window: categoryDetailWindow(selectedPeriod, mode),
    kind: intent.kind,
    level: level,
  );
  return switch (mode) {
    AnalysisPeriodMode.month => MonthTrendsPage(
      today: day,
      currentMonth: currentMonth,
      firstRecordMonth: first,
      bounds: bounds,
      basis: basis,
      selectedPeriod: selectedPeriod,
      selectedBreakdown: breakdown,
      period: trendsPeriod(
        items: items,
        state: state,
        endMonth: monthStartOf(basis.end),
        kind: intent.kind,
        level: level,
        today: day,
      ),
      usual: comparedWithUsual(
        items: items,
        selectedMonth: selectedPeriod,
        kind: intent.kind,
        firstRecordMonth: first,
        today: day,
      ),
    ),
    AnalysisPeriodMode.year => YearTrendsPage(
      today: day,
      currentMonth: currentMonth,
      firstRecordMonth: first,
      bounds: bounds,
      basis: basis,
      selectedPeriod: selectedPeriod,
      selectedBreakdown: breakdown,
      period: yearTrendsPeriod(
        items: items,
        state: state,
        endYear: basis.end,
        kind: intent.kind,
        level: level,
        today: day,
      ),
    ),
  };
}
