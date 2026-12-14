import 'package:analysis/analysis_query.dart';
import 'package:domain/domain.dart';

class PlansCashFlowQuery extends DatedLedgerQuery<PlansCashFlow> {
  const PlansCashFlowQuery();

  @override
  PlansCashFlow evaluate(LedgerView ledger, DateTime today) {
    return plansCashFlow(ledger: ledger, today: today);
  }
}
