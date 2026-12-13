import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import 'package:spendwise/ui/common/charts/trend_line_chart_constants.dart';
import 'package:spendwise/ui/theme/spendwise_text.dart';

// MARK: - TrendLineChartYLabels
@immutable
class TrendLineChartYLabels {
  const TrendLineChartYLabels({required this.min, required this.max});

  final String min;
  final String max;
}

// MARK: - TrendLineChart
class TrendLineChart extends StatelessWidget {
  const TrendLineChart({
    super.key,
    required this.values,
    required this.minY,
    required this.maxY,
    required this.highlightIndex,
    required this.xLabels,
    this.step = false,
    this.referenceY,
    this.yLabels,
  });

  final List<double> values;
  final double minY;
  final double maxY;
  final int highlightIndex;
  final List<String> xLabels;
  final bool step;
  final double? referenceY;
  final TrendLineChartYLabels? yLabels;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final highlightX = highlightIndex.toDouble();
    final lastX = (values.length - 1).toDouble();
    final spots = [
      for (var i = 0; i < values.length; i++) FlSpot(i.toDouble(), values[i]),
    ];
    final dot = FlDotData(
      checkToShowDot: (spot, _) => spot.x == highlightX,
      getDotPainter: (_, _, _, _) => FlDotCirclePainter(
        radius: trendLineChartDotRadius,
        color: colors.selectedMark,
        strokeWidth: trendLineChartDotStrokeWidth,
        strokeColor: colors.surface,
      ),
    );
    final line = LineChartBarData(
      spots: spots,
      color: colors.action,
      barWidth: trendLineChartLineWidth,
      isStepLineChart: step,
      dotData: dot,
    );
    final labelStyle = context.text.caption.copyWith(color: colors.subtext);
    final xIntervals = (xLabels.length - 1).clamp(
      trendLineChartMinimumXLabelIntervals,
      xLabels.length,
    );
    final bottomTitles = SideTitles(
      showTitles: true,
      reservedSize: trendLineChartXLabelReservedSize,
      interval: (lastX - trendLineChartFirstX) / xIntervals,
      getTitlesWidget: (value, meta) => _TrendLineChartXLabel(
        value: value,
        meta: meta,
        labels: xLabels,
        style: labelStyle,
      ),
    );
    final labels = yLabels;
    final leftTitles = labels == null
        ? const AxisTitles()
        : AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: trendLineChartYLabelReservedSize,
              interval: maxY - minY,
              getTitlesWidget: (value, meta) => _TrendLineChartYLabel(
                value: value,
                minY: minY,
                maxY: maxY,
                labels: labels,
                style: labelStyle,
              ),
            ),
          );
    final reference = referenceY;
    final data = LineChartData(
      minX: trendLineChartFirstX,
      maxX: lastX,
      minY: minY,
      maxY: maxY,
      gridData: const FlGridData(show: false),
      borderData: FlBorderData(show: false),
      titlesData: FlTitlesData(
        leftTitles: leftTitles,
        rightTitles: const AxisTitles(),
        topTitles: const AxisTitles(),
        bottomTitles: AxisTitles(sideTitles: bottomTitles),
      ),
      lineTouchData: const LineTouchData(enabled: false),
      extraLinesData: ExtraLinesData(
        horizontalLines: [
          if (reference != null)
            HorizontalLine(
              y: reference,
              color: colors.subtext,
              strokeWidth: trendLineChartReferenceWidth,
              dashArray: trendLineChartReferenceDashPattern,
            ),
        ],
      ),
      lineBarsData: [line],
    );
    return SizedBox(height: trendLineChartHeight, child: LineChart(data));
  }
}

class _TrendLineChartYLabel extends StatelessWidget {
  const _TrendLineChartYLabel({
    required this.value,
    required this.minY,
    required this.maxY,
    required this.labels,
    required this.style,
  });

  final double value;
  final double minY;
  final double maxY;
  final TrendLineChartYLabels labels;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    if (value == minY) return Text(labels.min, style: style);
    if (value == maxY) return Text(labels.max, style: style);
    return const SizedBox.shrink();
  }
}

class _TrendLineChartXLabel extends StatelessWidget {
  const _TrendLineChartXLabel({
    required this.value,
    required this.meta,
    required this.labels,
    required this.style,
  });

  final double value;
  final TitleMeta meta;
  final List<String> labels;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final index = (value / meta.appliedInterval).round();
    if (index < 0 || index >= labels.length) return const SizedBox.shrink();
    return SideTitleWidget(
      meta: meta,
      space: trendLineChartXLabelSpace,
      fitInside: SideTitleFitInsideData.fromTitleMeta(meta),
      child: Text(labels[index], style: style),
    );
  }
}
