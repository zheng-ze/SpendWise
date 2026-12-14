import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/boot/ledger_backed_notifier.dart';
import 'package:spendwise/boot/providers.dart';
import 'package:spendwise/ledger/analysis/queries/plans_cash_flow_query.dart';
import 'package:spendwise/ui/plans/plan_cash_flow/plans_cash_flow_mapping.dart';

// MARK: - PlansCashFlowNotifier
class PlansCashFlowNotifier extends AsyncNotifier<PlansCashFlowTileView?>
    with LedgerBackedNotifier<PlansCashFlowTileView?> {
  @override
  PlansCashFlowTileView? build() {
    ref.watch(todayProvider);
    final currentLedger = ledger;
    final queries = analysisQueries;
    final flow = queries.read(const PlansCashFlowQuery()).value;
    return plansCashFlowTile(ledger: currentLedger.state, flow: flow);
  }
}

// MARK: - Provider
final plansCashFlowViewModelProvider =
    AsyncNotifierProvider.autoDispose<
      PlansCashFlowNotifier,
      PlansCashFlowTileView?
    >(PlansCashFlowNotifier.new, retry: (_, _) => null);
