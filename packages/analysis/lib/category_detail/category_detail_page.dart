import 'package:analysis/breakdowns/analysis_category_scope.dart';
import 'package:analysis/breakdowns/scoped_trend.dart';
import 'package:analysis/category_detail/category_detail.dart';
import 'package:analysis/read_models/analysis_item.dart';
import 'package:analysis/trends/trends_calendar.dart';
import 'package:analysis/trends/trends_intent.dart';
import 'package:domain/domain.dart';
import 'package:meta/meta.dart';

@immutable
class CategoryDetailPage {
  const CategoryDetailPage({
    required this.today,
    required this.context,
    required this.basis,
    required this.selectedPeriod,
    required this.period,
    required this.spread,
  });

  final DateTime today;

  final TrendsContext context;

  final TrendsBasis basis;

  final DateTime selectedPeriod;

  final CategoryDetailPeriod period;

  final CategoryDetailSpread spread;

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
  final context = TrendsContext(currentMonth: currentMonth, bounds: bounds);
  final basis = trend.effective(context);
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
    context: context,
    basis: basis,
    selectedPeriod: selectedPeriod,
    period: incoming,
    spread: spread,
  );
}
