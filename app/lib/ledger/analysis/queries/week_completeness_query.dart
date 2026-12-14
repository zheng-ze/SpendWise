import 'package:domain/domain.dart';
import 'package:spendwise/ledger/analysis/analysis_query.dart';
import 'package:spendwise/ledger/analysis/insights/completeness.dart';

class WeekCompletenessQuery extends DatedLedgerQuery<PeriodCompletenessResult> {
  WeekCompletenessQuery({required DateTime containingDay})
    : window = weekWindow(containingDay);

  final DateRange window;

  @override
  PeriodCompletenessResult evaluate(LedgerView ledger, DateTime today) {
    return periodCompleteness(ledger: ledger, window: window, today: today);
  }

  @override
  List<Object?> get props => [window];
}
