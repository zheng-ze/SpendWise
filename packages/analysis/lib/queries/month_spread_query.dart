import 'package:analysis/analysis_query.dart';
import 'package:analysis/breakdowns/scoped_trend.dart';
import 'package:analysis/summaries/month_spread.dart';
import 'package:domain/domain.dart';

class MonthSpreadQuery extends ItemsQuery<MonthSpread> {
  MonthSpreadQuery({required DateTime endMonth, required this.kind})
    : endMonth = monthWindow(endMonth).start;

  final DateTime endMonth;

  final CategoryKind kind;

  @override
  MonthSpread evaluate(ItemsInput input) {
    rejectFuture(
      isFuture: isFuturePeriod(endMonth, AnalysisPeriodMode.month, input.today),
      value: endMonth,
      name: 'endMonth',
      message: 'Month is in the future.',
    );
    return monthSpread(
      items: input.items,
      endMonth: endMonth,
      kind: kind,
      firstRecordMonth: input.firstRecord,
      today: input.today,
    );
  }

  @override
  List<Object?> get props => [endMonth, kind];
}
