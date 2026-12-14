import 'package:domain/domain.dart';
import 'package:spendwise/ledger/analysis/analysis_query.dart';
import 'package:spendwise/ledger/analysis/scope.dart';
import 'package:spendwise/ledger/analysis/summaries/calendar.dart';

class CalendarDaysQuery extends DatedLedgerQuery<List<CalendarDay>> {
  CalendarDaysQuery({required DateRange window, Set<String>? sourceIDs})
    : window = canonicalWindow(window),
      sourceIDs = normalizedScope(sourceIDs);

  final DateRange window;

  final Set<String>? sourceIDs;

  @override
  List<CalendarDay> evaluate(LedgerView ledger, DateTime today) {
    return calendarDays(
      ledger: ledger,
      today: today,
      window: window,
      sourceIDs: sourceIDs,
    );
  }

  @override
  List<Object?> get props => [window, sourceIDs];
}
