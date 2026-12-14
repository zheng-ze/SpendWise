import 'package:domain/domain.dart';
import 'package:spendwise/ledger/analysis/analysis_query.dart';
import 'package:spendwise/ledger/analysis/summaries/biggest_entries.dart';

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
