import 'package:domain/domain.dart';
import 'package:spendwise/ledger/analysis/analysis_query.dart';

class SafeToSpendQuery extends DatedLedgerQuery<SafeToSpend> {
  const SafeToSpendQuery();

  @override
  SafeToSpend evaluate(LedgerView ledger, DateTime today) {
    return safeToSpend(ledger: ledger, today: today);
  }

  @override
  List<Object?> get props => [];
}
