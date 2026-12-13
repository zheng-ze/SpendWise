import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:spendwise/ui/accounts/net_worth_trend/net_worth_trend_constants.dart';
import 'package:spendwise/ui/accounts/net_worth_trend/net_worth_trend_mapping.dart';
import 'package:spendwise/ui/accounts/net_worth_trend/net_worth_trend_view_model.dart';
import 'package:spendwise/ui/common/charts/chart_legend_item.dart';
import 'package:spendwise/ui/common/charts/trend_line_chart.dart';
import 'package:spendwise/ui/common/sheets/tray.dart';
import 'package:spendwise/ui/format/amount_style.dart';
import 'package:spendwise/ui/theme/spendwise_text.dart';

// MARK: - NetWorthTrendSection
class NetWorthTrendSection extends ConsumerWidget {
  const NetWorthTrendSection({super.key, this.bottomGap = 0});

  final double bottomGap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(netWorthTrendViewModelProvider).value;
    if (view == null) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.only(bottom: bottomGap),
      child: NetWorthTrendTile(view: view),
    );
  }
}

// MARK: - NetWorthTrendColumn
class NetWorthTrendColumn extends StatelessWidget {
  const NetWorthTrendColumn({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: netWorthTrendColumnPadding,
      children: const [NetWorthTrendSection()],
    );
  }
}

// MARK: - NetWorthTrendTile
class NetWorthTrendTile extends StatelessWidget {
  const NetWorthTrendTile({super.key, required this.view});

  final NetWorthTrendTileView view;

  @override
  Widget build(BuildContext context) {
    final aside = Text(
      view.aside,
      style: context.text.body.copyWith(color: context.colors.subtext),
    );
    final changeStyle = context.text.small.copyWith(
      color: AmountStyle.of(context, kind: view.changeKind).color,
    );
    final note = view.note;
    final noteStyle = context.text.caption.copyWith(
      color: context.colors.subtext,
    );
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        NetWorthTrendSummary(view: view),
        const SizedBox(height: netWorthTrendSummaryToChangeGap),
        Text(view.change, style: changeStyle),
        const SizedBox(height: netWorthTrendChangeToChartGap),
        NetWorthTrendLineChart(chart: view.chart),
        const SizedBox(height: netWorthTrendChartToLegendGap),
        const NetWorthTrendLegend(),
        if (note != null) ...[
          const SizedBox(height: netWorthTrendLegendToNoteGap),
          Text(note, style: noteStyle),
        ],
      ],
    );
    return Tray(title: netWorthTrendTitle, trailing: aside, child: content);
  }
}

// MARK: - Summary
class NetWorthTrendSummary extends StatelessWidget {
  const NetWorthTrendSummary({super.key, required this.view});

  final NetWorthTrendTileView view;

  @override
  Widget build(BuildContext context) {
    final subtext = context.text.body.copyWith(color: context.colors.subtext);
    final label = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(netWorthTrendLabel, style: subtext),
        const SizedBox(height: netWorthTrendSubGap),
        Text(view.subLine, style: subtext),
      ],
    );
    final headlineStyle = context.text.headline.copyWith(
      color: AmountStyle.of(context, signedValue: view.headlineValue).color,
    );
    final headline = Text(view.headline, style: headlineStyle);
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      spacing: netWorthTrendSummaryGap,
      runSpacing: netWorthTrendSummaryRunGap,
      children: [label, headline],
    );
  }
}

// MARK: - Chart
class NetWorthTrendLineChart extends StatelessWidget {
  const NetWorthTrendLineChart({super.key, required this.chart});

  final NetWorthTrendChart chart;

  @override
  Widget build(BuildContext context) {
    return TrendLineChart(
      values: chart.values,
      minY: chart.minY,
      maxY: chart.maxY,
      highlightIndex: chart.values.length - 1,
      xLabels: chart.monthLabels,
    );
  }
}

// MARK: - Legend
class NetWorthTrendLegend extends StatelessWidget {
  const NetWorthTrendLegend({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final lineMark = DecoratedBox(
      decoration: BoxDecoration(color: colors.action),
      child: const SizedBox(
        width: netWorthTrendLegendLineLength,
        height: netWorthTrendLegendLineHeight,
      ),
    );
    final dotMark = DecoratedBox(
      decoration: BoxDecoration(
        color: colors.selectedMark,
        shape: BoxShape.circle,
      ),
      child: const SizedBox.square(dimension: netWorthTrendLegendDotSize),
    );
    return Row(
      children: [
        ChartLegendItem(label: netWorthTrendLineLegend, swatch: lineMark),
        const SizedBox(width: netWorthTrendLegendItemGap),
        ChartLegendItem(label: netWorthTrendNowLegend, swatch: dotMark),
      ],
    );
  }
}
