import 'package:flutter/material.dart';

import 'package:spendwise/ui/common/charts/trend_line_chart.dart';
import 'package:spendwise/ui/common/lists/date_badge.dart';
import 'package:spendwise/ui/common/lists/medallion_row.dart';
import 'package:spendwise/ui/common/sheets/tray.dart';
import 'package:spendwise/ui/format/amount_style.dart';
import 'package:spendwise/ui/plans/plan_cash_flow/plans_cash_flow_constants.dart';
import 'package:spendwise/ui/plans/plan_cash_flow/plans_cash_flow_mapping.dart';
import 'package:spendwise/ui/theme/spendwise_text.dart';

// MARK: - PlansCashFlowTile
class PlansCashFlowTile extends StatelessWidget {
  const PlansCashFlowTile({super.key, required this.view});

  final PlansCashFlowTileView view;

  @override
  Widget build(BuildContext context) {
    final aside = Text(
      plansCashFlowAside,
      style: context.text.body.copyWith(color: context.colors.subtext),
    );
    final headline = PlansCashFlowHeadline(
      endBalance: view.endBalance,
      subLine: view.subLine,
    );
    final chart = PlansCashFlowLineChart(chart: view.chart);
    final lowest = PlansCashFlowLowestLabel(label: view.lowestLabel);
    final rows = [
      for (final row in view.rows)
        PlansCashFlowRowView(key: ValueKey(row.key), row: row),
    ];
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        headline,
        const SizedBox(height: plansCashFlowHeadlineToChartGap),
        chart,
        const SizedBox(height: plansCashFlowChartToLowestGap),
        lowest,
        const SizedBox(height: plansCashFlowLowestToRowsGap),
        ...rows,
      ],
    );
    return Tray(title: plansCashFlowTitle, trailing: aside, child: content);
  }
}

// MARK: - Headline
class PlansCashFlowHeadline extends StatelessWidget {
  const PlansCashFlowHeadline({
    super.key,
    required this.endBalance,
    required this.subLine,
  });

  final String endBalance;
  final String subLine;

  @override
  Widget build(BuildContext context) {
    final balance = Text(endBalance, style: context.text.headline);
    final sub = Text(
      subLine,
      style: context.text.body.copyWith(color: context.colors.subtext),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        balance,
        const SizedBox(height: plansCashFlowHeadlineGap),
        sub,
      ],
    );
  }
}

// MARK: - Chart
class PlansCashFlowLineChart extends StatelessWidget {
  const PlansCashFlowLineChart({super.key, required this.chart});

  final PlansCashFlowChart chart;

  @override
  Widget build(BuildContext context) {
    return TrendLineChart(
      values: chart.balances,
      minY: chart.minY,
      maxY: chart.maxY,
      highlightIndex: chart.lowestIndex,
      xLabels: chart.dateLabels,
      step: true,
      referenceY: chart.todayBalance,
      yLabels: TrendLineChartYLabels(min: chart.minLabel, max: chart.maxLabel),
    );
  }
}

// MARK: - Lowest label
class PlansCashFlowLowestLabel extends StatelessWidget {
  const PlansCashFlowLowestLabel({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final dot = DecoratedBox(
      decoration: BoxDecoration(
        color: context.colors.selectedMark,
        shape: BoxShape.circle,
      ),
      child: const SizedBox.square(dimension: plansCashFlowLowestDotSize),
    );
    final text = Text(
      label,
      style: context.text.caption.copyWith(color: context.colors.subtext),
    );
    return Row(
      children: [
        dot,
        const SizedBox(width: plansCashFlowLowestDotGap),
        Expanded(child: text),
      ],
    );
  }
}

// MARK: - Row
class PlansCashFlowRowView extends StatelessWidget {
  const PlansCashFlowRowView({super.key, required this.row});

  final PlansCashFlowRow row;

  @override
  Widget build(BuildContext context) {
    final amountStyle = context.text.small.copyWith(
      color: AmountStyle.of(context, kind: row.kind).color,
    );
    final amount = Padding(
      padding: const EdgeInsets.only(left: plansCashFlowAmountGap),
      child: Text(row.amount, style: amountStyle),
    );
    final content = MedallionRow(
      leading: DateBadge(day: row.day, month: row.month),
      title: row.name,
      subtitle: row.effect,
      trailing: amount,
    );
    return Padding(padding: plansCashFlowRowPadding, child: content);
  }
}
