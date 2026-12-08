import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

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
    final colors = context.colors;
    final spots = [
      for (var i = 0; i < chart.balances.length; i++)
        FlSpot(i.toDouble(), chart.balances[i]),
    ];
    final lowestX = chart.lowestIndex.toDouble();
    final dot = FlDotData(
      checkToShowDot: (spot, _) => spot.x == lowestX,
      getDotPainter: (_, _, _, _) => FlDotCirclePainter(
        radius: plansCashFlowDotRadius,
        color: colors.selectedMark,
        strokeWidth: plansCashFlowDotStrokeWidth,
        strokeColor: colors.surface,
      ),
    );
    final balance = LineChartBarData(
      spots: spots,
      color: colors.action,
      barWidth: plansCashFlowLineWidth,
      isStepLineChart: true,
      dotData: dot,
    );
    final todayLine = HorizontalLine(
      y: chart.todayBalance,
      color: colors.subtext,
      strokeWidth: plansCashFlowTodayLineWidth,
      dashArray: plansCashFlowTodayDashPattern,
    );
    final labelStyle = context.text.caption.copyWith(color: colors.subtext);
    final leftTitles = SideTitles(
      showTitles: true,
      reservedSize: plansCashFlowAxisLabelReservedSize,
      interval: chart.maxY - chart.minY,
      getTitlesWidget: (value, meta) => _PlansCashFlowAxisLabel(
        value: value,
        chart: chart,
        style: labelStyle,
      ),
    );
    final lastX = (chart.balances.length - 1).toDouble();
    final bottomTitles = SideTitles(
      showTitles: true,
      reservedSize: plansCashFlowDateLabelReservedSize,
      interval:
          (lastX - plansCashFlowFirstX) / (plansCashFlowDateLabelCount - 1),
      getTitlesWidget: (value, meta) => _PlansCashFlowDateLabel(
        value: value,
        meta: meta,
        chart: chart,
        style: labelStyle,
      ),
    );
    final data = LineChartData(
      minX: plansCashFlowFirstX,
      maxX: lastX,
      minY: chart.minY,
      maxY: chart.maxY,
      gridData: const FlGridData(show: false),
      borderData: FlBorderData(show: false),
      titlesData: FlTitlesData(
        leftTitles: AxisTitles(sideTitles: leftTitles),
        rightTitles: const AxisTitles(),
        topTitles: const AxisTitles(),
        bottomTitles: AxisTitles(sideTitles: bottomTitles),
      ),
      lineTouchData: const LineTouchData(enabled: false),
      extraLinesData: ExtraLinesData(horizontalLines: [todayLine]),
      lineBarsData: [balance],
    );
    return SizedBox(height: plansCashFlowChartHeight, child: LineChart(data));
  }
}

class _PlansCashFlowAxisLabel extends StatelessWidget {
  const _PlansCashFlowAxisLabel({
    required this.value,
    required this.chart,
    required this.style,
  });

  final double value;
  final PlansCashFlowChart chart;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    if (value == chart.minY) return Text(chart.minLabel, style: style);
    if (value == chart.maxY) return Text(chart.maxLabel, style: style);
    return const SizedBox.shrink();
  }
}

class _PlansCashFlowDateLabel extends StatelessWidget {
  const _PlansCashFlowDateLabel({
    required this.value,
    required this.meta,
    required this.chart,
    required this.style,
  });

  final double value;
  final TitleMeta meta;
  final PlansCashFlowChart chart;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final index = (value / meta.appliedInterval).round();
    if (index < 0 || index >= chart.dateLabels.length) {
      return const SizedBox.shrink();
    }
    return SideTitleWidget(
      meta: meta,
      space: plansCashFlowDateLabelSpace,
      fitInside: SideTitleFitInsideData.fromTitleMeta(meta),
      child: Text(chart.dateLabels[index], style: style),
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
