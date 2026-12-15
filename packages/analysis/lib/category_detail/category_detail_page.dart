import 'package:analysis/breakdowns/analysis_category_scope.dart';
import 'package:analysis/breakdowns/scoped_trend.dart';
import 'package:analysis/category_detail/category_detail.dart';
import 'package:analysis/read_models/analysis_item.dart';
import 'package:analysis/trends/trends_calendar.dart';
import 'package:analysis/trends/trends_intent.dart';
import 'package:domain/domain.dart';
import 'package:meta/meta.dart';

/// Everything the Category Detail page reads for one route and trend intent,
/// evaluated against one ledger snapshot: the incoming period's totals and
/// entries, and the scoped trend with its selected period. The trend's bounds
/// come from the first record in the effective scope. It carries domain values
/// only.
@immutable
class CategoryDetailPage {
  const CategoryDetailPage({
    required this.today,
    required this.currentMonth,
    required this.bounds,
    required this.basis,
    required this.selectedPeriod,
    required this.period,
    required this.spread,
  });

  final DateTime today;

  /// The month serial of [today].
  final int currentMonth;

  final TrendsBounds bounds;

  final TrendsBasis basis;

  /// The start of the trend's selected month or year.
  final DateTime selectedPeriod;

  /// The incoming period, which the trend never moves.
  final CategoryDetailPeriod period;

  final CategoryDetailSpread spread;

  TrendsContext get context =>
      TrendsContext(currentMonth: currentMonth, bounds: bounds);

  /// The index of the selected period among the spread's slots.
  int get selectedIndex =>
      spread.slots.indexWhere((slot) => slot.period == selectedPeriod);
}

CategoryDetailPage categoryDetailPage({
  required LedgerView state,
  required Iterable<AnalysisItem> items,
  required String mainID,
  required AnalysisCategoryScope scope,
  required DateTime period,
  required AnalysisPeriodMode periodMode,
  required TrendsIntent trend,
  required DateTime today,
}) {
  final day = startOfDayUtc(today);
  final incoming = categoryDetailPeriod(
    state: state,
    items: items,
    mainID: mainID,
    kind: trend.kind,
    scope: scope,
    period: period,
    mode: periodMode,
  );
  final currentMonth = monthSerial(day);
  final bounds = TrendsBounds.fromFirstRecord(
    incoming.firstRecord,
    currentMonth,
  );
  final basis = trend.effective(
    TrendsContext(currentMonth: currentMonth, bounds: bounds),
  );
  final selectedPeriod = periodStartOf(trend.mode, basis.selected);
  final spread = categoryDetailSpread(
    state: state,
    items: items,
    mainID: incoming.mainID,
    kind: trend.kind,
    scope: incoming.scope,
    endPeriod: periodStartOf(trend.mode, basis.end),
    mode: trend.mode,
    selectedPeriod: selectedPeriod,
    today: day,
  );
  return CategoryDetailPage(
    today: day,
    currentMonth: currentMonth,
    bounds: bounds,
    basis: basis,
    selectedPeriod: selectedPeriod,
    period: incoming,
    spread: spread,
  );
}
