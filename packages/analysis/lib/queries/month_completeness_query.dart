import 'package:analysis/analysis_query.dart';
import 'package:analysis/insights/completeness.dart';
import 'package:domain/domain.dart';

class MonthCompletenessQuery
    extends DatedLedgerQuery<PeriodCompletenessResult> {
  MonthCompletenessQuery({required DateTime month})
    : window = monthWindow(month);

  final DateRange window;

  @override
  PeriodCompletenessResult evaluate(LedgerView ledger, DateTime today) {
    return periodCompleteness(ledger: ledger, window: window, today: today);
  }

  @override
  List<Object?> get props => [window];
}
