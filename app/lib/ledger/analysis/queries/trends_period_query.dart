import 'package:domain/domain.dart';
import 'package:spendwise/ledger/analysis/analysis_query.dart';
import 'package:spendwise/ledger/analysis/breakdowns/category_breakdown.dart';
import 'package:spendwise/ledger/analysis/breakdowns/scoped_trend.dart';
import 'package:spendwise/ledger/analysis/summaries/trends_period.dart';

class TrendsPeriodQuery extends ItemsQuery<TrendsPeriod> {
  TrendsPeriodQuery({
    required DateTime endPeriod,
    required this.mode,
    required this.kind,
    required this.level,
  }) : anchor = switch (mode) {
         AnalysisPeriodMode.month => monthWindow(endPeriod).start,
         AnalysisPeriodMode.year => DateTime.utc(endPeriod.year),
       };

  final DateTime anchor;

  final AnalysisPeriodMode mode;

  final CategoryKind kind;

  final BreakdownLevel level;

  @override
  TrendsPeriod evaluate(ItemsInput input) {
    final futureYear =
        mode == AnalysisPeriodMode.year && anchor.year > input.today.year;
    if (futureYear) {
      throw ArgumentError.value(
        anchor,
        'endPeriod',
        'Period is in the future.',
      );
    }
    return switch (mode) {
      AnalysisPeriodMode.month => trendsPeriod(
        items: input.items,
        state: input.ledger,
        endMonth: anchor,
        kind: kind,
        level: level,
        today: input.today,
      ),
      AnalysisPeriodMode.year => yearTrendsPeriod(
        items: input.items,
        state: input.ledger,
        endYear: anchor.year,
        kind: kind,
        level: level,
        today: input.today,
      ),
    };
  }

  @override
  List<Object?> get props => [anchor, mode, kind, level];
}
