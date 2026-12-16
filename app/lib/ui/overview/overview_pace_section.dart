import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:ocr/ocr.dart' show sameDouble;
import 'package:spendwise/ui/common/base/section_state.dart';
import 'package:spendwise/ui/common/feedback/loading_skeleton.dart';
import 'package:spendwise/ui/common/sheets/tray.dart';
import 'package:spendwise/ui/format/amount_style.dart';
import 'package:spendwise/ui/format/money_format.dart';
import 'package:spendwise/ui/overview/overview_constants.dart';
import 'package:spendwise/ui/overview/overview_pace_mapping.dart';
import 'package:spendwise/ui/overview/overview_rows.dart';
import 'package:spendwise/ui/overview/overview_view_model.dart';
import 'package:spendwise/ui/theme/spendwise_text.dart';

// MARK: - Tray

class PaceVsUsualTray extends StatelessWidget {
  const PaceVsUsualTray({
    super.key,
    required this.pace,
    required this.viewModel,
  });

  final SectionState<OverviewPaceVsUsual> pace;
  final OverviewViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final content = switch (pace) {
      SectionFailed() => OverviewLoadError(
        message: overviewPaceErrorTitle,
        onRetry: viewModel.retryReads,
      ),
      SectionLoading() => const LoadingSkeleton(),
      SectionReady(:final value) => switch (value) {
        OverviewPaceHistoryNeeded() => const _PaceHistoryNeeded(),
        OverviewPaceAvailable() => PaceVsUsualContent(pace: value),
      },
    };
    return SizedBox(
      width: overviewFullWidth,
      child: Tray(title: overviewPaceTitle, child: content),
    );
  }
}

// MARK: - History needed

class _PaceHistoryNeeded extends StatelessWidget {
  const _PaceHistoryNeeded();

  @override
  Widget build(BuildContext context) {
    final title = Text(
      overviewPaceHistoryNeededTitle,
      style: context.text.body.copyWith(fontWeight: SpendWiseText.semibold),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        title,
        const SizedBox(height: overviewHistoryNeededGap),
        const OverviewEmptyCopy(overviewPaceHistoryNeededBody),
      ],
    );
  }
}

// MARK: - Content

class PaceVsUsualContent extends StatelessWidget {
  const PaceVsUsualContent({super.key, required this.pace});

  final OverviewPaceAvailable pace;

  static const _gapBottomGap = 6.0;
  static const _summaryBottomGap = 12.0;
  static const _chartBottomGap = 8.0;

  @override
  Widget build(BuildContext context) {
    final isAhead = pace.direction == OverviewPaceDirection.ahead;
    final suffix = isAhead ? overviewPaceAheadSuffix : overviewPaceBehindSuffix;
    final kind = isAhead ? AmountKind.expense : AmountKind.income;
    final gap = Text(
      '${pace.gap}$suffix',
      style: context.text.small.copyWith(
        color: AmountStyle.of(context, kind: kind).color,
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        gap,
        const SizedBox(height: _gapBottomGap),
        OverviewEmptyCopy(pace.summary),
        const SizedBox(height: _summaryBottomGap),
        PaceLineChart(chart: pace.chart),
        const SizedBox(height: _chartBottomGap),
        _PaceLegend(monthLabel: pace.monthLabel),
      ],
    );
  }
}

// MARK: - Legend

class _PaceLegend extends StatelessWidget {
  const _PaceLegend({required this.monthLabel});

  final String monthLabel;

  static const _itemGap = 16.0;
  static const _lineGap = 8.0;

  @override
  Widget build(BuildContext context) {
    final soFar = _PaceLegendItem(
      label: '$monthLabel$overviewPaceSoFarLegendSuffix',
      color: context.colors.action,
      dashed: false,
    );
    final usual = _PaceLegendItem(
      label: overviewPaceUsualLegend,
      color: context.colors.subtext,
      dashed: true,
    );
    return Wrap(
      spacing: _itemGap,
      runSpacing: _lineGap,
      children: [soFar, usual],
    );
  }
}

class _PaceLegendItem extends StatelessWidget {
  const _PaceLegendItem({
    required this.label,
    required this.color,
    required this.dashed,
  });

  final String label;
  final Color color;
  final bool dashed;

  static const _swatchWidth = 16.0;
  static const _swatchHeight = 2.0;
  static const _swatchGap = 6.0;

  @override
  Widget build(BuildContext context) {
    final swatch = CustomPaint(
      size: const Size(_swatchWidth, _swatchHeight),
      painter: _SwatchPainter(color: color, dashed: dashed),
    );
    final text = Text(
      label,
      style: context.text.caption.copyWith(color: context.colors.subtext),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        swatch,
        const SizedBox(width: _swatchGap),
        text,
      ],
    );
  }
}

class _SwatchPainter extends CustomPainter {
  const _SwatchPainter({required this.color, required this.dashed});

  final Color color;
  final bool dashed;

  static const _dashLength = 4.0;
  static const _dashGap = 3.0;
  static const _origin = 0.0;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = size.height;
    final y = size.height / 2;
    final step = dashed ? _dashLength + _dashGap : size.width;
    final length = dashed ? _dashLength : size.width;
    for (var x = _origin; x < size.width; x += step) {
      final end = (x + length).clamp(_origin, size.width);
      canvas.drawLine(Offset(x, y), Offset(end, y), paint);
    }
  }

  @override
  bool shouldRepaint(_SwatchPainter old) =>
      old.color != color || old.dashed != dashed;
}

// MARK: - Chart

class PaceLineChart extends StatelessWidget {
  const PaceLineChart({super.key, required this.chart});

  final OverviewPaceChart chart;

  static const _height = 120.0;
  static const _lineWidth = 2.0;
  static const _usualLineWidth = 1.5;
  static const _dashLength = 5;
  static const _dashGap = 4;
  static const _usualDashPattern = [_dashLength, _dashGap];
  static const _dotRadius = 4.0;
  static const _dotStrokeWidth = 2.0;
  static const _firstDay = 1.0;
  static const _minY = 0.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final spots = [
      for (var i = 0; i < chart.spent.length; i++)
        FlSpot(_firstDay + i, chart.spent[i]),
    ];
    final todayDay = chart.todayDay.toDouble();
    final dot = FlDotData(
      checkToShowDot: (spot, _) => sameDouble(spot.x, todayDay),
      getDotPainter: (_, _, _, _) => FlDotCirclePainter(
        radius: _dotRadius,
        color: colors.action,
        strokeWidth: _dotStrokeWidth,
        strokeColor: colors.surface,
      ),
    );
    final soFar = LineChartBarData(
      spots: spots,
      color: colors.action,
      barWidth: _lineWidth,
      isStrokeCapRound: true,
      dotData: dot,
    );
    final usual = LineChartBarData(
      spots: [
        FlSpot(_firstDay, chart.usualStart),
        FlSpot(chart.daysInMonth.toDouble(), chart.usualEnd),
      ],
      color: colors.subtext,
      barWidth: _usualLineWidth,
      dashArray: _usualDashPattern,
      dotData: const FlDotData(show: false),
    );
    final data = LineChartData(
      minX: _firstDay,
      maxX: chart.daysInMonth.toDouble(),
      minY: _minY,
      maxY: chart.maxY,
      gridData: const FlGridData(show: false),
      borderData: FlBorderData(show: false),
      titlesData: const FlTitlesData(show: false),
      lineTouchData: const LineTouchData(enabled: false),
      lineBarsData: [usual, soFar],
    );
    return SizedBox(height: _height, child: LineChart(data));
  }
}
