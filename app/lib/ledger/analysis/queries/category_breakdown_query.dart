import 'package:domain/domain.dart';
import 'package:spendwise/ledger/analysis/analysis_query.dart';
import 'package:spendwise/ledger/analysis/breakdowns/category_breakdown.dart';
import 'package:spendwise/ledger/analysis/breakdowns/scoped_trend.dart';
import 'package:spendwise/ledger/analysis/category_detail/category_detail_scope.dart';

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
