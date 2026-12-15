import 'package:analysis/analysis_query.dart';
import 'package:analysis/read_models/plans_cash_flow.dart';
import 'package:analysis/read_models/plans_cash_flow_computation.dart';
import 'package:domain/domain.dart';

class PlansCashFlowQuery extends DatedLedgerQuery<PlansCashFlow> {
  const PlansCashFlowQuery();

  @override
  PlansCashFlow evaluate(LedgerView ledger, DateTime today) {
    return plansCashFlow(ledger: ledger, today: today);
  }
}
