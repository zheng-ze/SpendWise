import 'package:domain/domain.dart';
import 'package:spendwise/ledger/analysis/analysis_query.dart';
import 'package:spendwise/ledger/analysis/summaries/day_of_week_pattern.dart';

const _monthsBeforeEnd = 11;

class DayOfWeekPatternQuery extends ItemsQuery<DayOfWeekPattern> {
  DayOfWeekPatternQuery({required DateTime endMonth})
    : endMonth = monthWindow(endMonth).start;

  final DateTime endMonth;

  @override
  DayOfWeekPattern evaluate(ItemsInput input) {
    final window = DateRange(
      DateTime.utc(endMonth.year, endMonth.month - _monthsBeforeEnd),
      monthWindow(endMonth).end,
    );
    return dayOfWeekPattern(
      items: input.items,
      ledger: input.ledger,
      window: window,
      today: input.today,
    );
  }

  @override
  List<Object?> get props => [endMonth];
}
