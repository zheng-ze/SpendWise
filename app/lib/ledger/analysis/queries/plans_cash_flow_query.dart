import 'package:domain/domain.dart';
import 'package:spendwise/ledger/analysis/analysis_query.dart';

class PlansCashFlowQuery extends DatedLedgerQuery<PlansCashFlow> {
  const PlansCashFlowQuery();

  @override
  PlansCashFlow evaluate(LedgerView ledger, DateTime today) {
    return plansCashFlow(ledger: ledger, today: today);
  }

  @override
  List<Object?> get props => [];
}
