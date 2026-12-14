import 'package:analysis/analysis_query.dart';
import 'package:analysis/summaries/by_account.dart';
import 'package:domain/domain.dart';

class ByAccountQuery extends LedgerQuery<ByAccount> {
  ByAccountQuery({required DateRange window})
    : window = canonicalWindow(window);

  final DateRange window;

  @override
  ByAccount evaluate(LedgerView ledger) {
    return byAccount(ledger: ledger, window: window);
  }

  @override
  List<Object?> get props => [window];
}
