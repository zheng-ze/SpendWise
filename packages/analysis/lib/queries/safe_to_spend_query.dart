import 'package:analysis/analysis_query.dart';
import 'package:analysis/read_models/safe_to_spend.dart';
import 'package:analysis/read_models/safe_to_spend_computation.dart';
import 'package:domain/domain.dart';

class SafeToSpendQuery extends DatedLedgerQuery<SafeToSpend> {
  const SafeToSpendQuery();

  @override
  SafeToSpend evaluate(LedgerView ledger, DateTime today) {
    return safeToSpend(ledger: ledger, today: today);
  }
}
