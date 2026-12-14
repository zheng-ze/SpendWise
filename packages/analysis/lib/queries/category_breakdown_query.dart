import 'package:analysis/analysis_query.dart';
import 'package:analysis/breakdowns/category_breakdown.dart';
import 'package:analysis/breakdowns/scoped_trend.dart';
import 'package:analysis/category_detail/category_detail_scope.dart';
import 'package:domain/domain.dart';

class CategoryBreakdownQuery extends ItemsQuery<PeriodBreakdown> {
  CategoryBreakdownQuery({
    required DateTime period,
    required this.mode,
    required this.kind,
    required this.level,
  }) : window = categoryDetailWindow(startOfDayUtc(period), mode);

  final DateRange window;

  final AnalysisPeriodMode mode;

  final CategoryKind kind;

  final BreakdownLevel level;

  @override
  PeriodBreakdown evaluate(ItemsInput input) {
    return categoryBreakdown(
      items: input.items,
      state: input.ledger,
      window: window,
      kind: kind,
      level: level,
    );
  }

  @override
  List<Object?> get props => [window, mode, kind, level];
}
