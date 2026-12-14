import 'package:analysis/analysis_query.dart';
import 'package:analysis/summaries/biggest_entries.dart';
import 'package:domain/domain.dart';

class BiggestEntriesQuery extends LedgerQuery<List<BiggestEntry>> {
  BiggestEntriesQuery({required DateRange window})
    : window = canonicalWindow(window);

  final DateRange window;

  @override
  List<BiggestEntry> evaluate(LedgerView ledger) {
    return biggestEntries(ledger: ledger, window: window);
  }

  @override
  List<Object?> get props => [window];
}
