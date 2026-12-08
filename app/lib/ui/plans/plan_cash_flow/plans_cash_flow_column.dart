import 'package:flutter/material.dart';

import 'package:spendwise/ui/plans/plan_cash_flow/plans_cash_flow_mapping.dart';
import 'package:spendwise/ui/plans/plan_cash_flow/plans_cash_flow_tile.dart';

// MARK: - Constants
const _contentPadding = EdgeInsets.all(12);

// MARK: - PlansCashFlowColumn
class PlansCashFlowColumn extends StatelessWidget {
  const PlansCashFlowColumn({super.key, required this.view});

  final PlansCashFlowTileView? view;

  @override
  Widget build(BuildContext context) {
    final tileView = view;
    if (tileView == null) return const SizedBox.shrink();
    return ListView(
      padding: _contentPadding,
      children: [PlansCashFlowTile(view: tileView)],
    );
  }
}
