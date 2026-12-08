import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:spendwise/boot/providers.dart';
import 'package:spendwise/ui/common/base/ledger_backed_notifier.dart';
import 'package:spendwise/ui/plans/plan_cash_flow/plans_cash_flow_mapping.dart';

// MARK: - PlansCashFlowNotifier
class PlansCashFlowNotifier extends AsyncNotifier<PlansCashFlowTileView?>
    with LedgerBackedNotifier<PlansCashFlowTileView?> {
  @override
  PlansCashFlowTileView? build() {
    ref.watch(todayProvider);
    final currentLedger = ledger;
    final queries = analysisQueries;
    final flow = queries.readPlansCashFlow().value;
    return plansCashFlowTile(ledger: currentLedger.state, flow: flow);
  }
}

// MARK: - Provider
final plansCashFlowViewModelProvider =
    AsyncNotifierProvider.autoDispose<
      PlansCashFlowNotifier,
      PlansCashFlowTileView?
    >(PlansCashFlowNotifier.new, retry: (_, _) => null);
