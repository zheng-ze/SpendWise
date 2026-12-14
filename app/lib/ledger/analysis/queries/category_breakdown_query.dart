import 'package:domain/domain.dart';
import 'package:spendwise/ledger/analysis/analysis_query.dart';
import 'package:spendwise/ledger/analysis/breakdowns/category_breakdown.dart';
import 'package:spendwise/ledger/analysis/breakdowns/scoped_trend.dart';

class CategoryBreakdownQuery extends ItemsQuery<PeriodBreakdown> {
  CategoryBreakdownQuery({
    required DateTime period,
    required this.mode,
    required this.kind,
    required this.level,
  }) : window = _windowOf(startOfDayUtc(period), mode);

  final DateRange window;

  final AnalysisPeriodMode mode;

  final CategoryKind kind;

  final BreakdownLevel level;

  static DateRange _windowOf(DateTime day, AnalysisPeriodMode mode) {
    return switch (mode) {
      AnalysisPeriodMode.month => monthWindow(day),
      AnalysisPeriodMode.year => DateRange(
        DateTime.utc(day.year),
        DateTime.utc(day.year + 1),
      ),
    };
  }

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
