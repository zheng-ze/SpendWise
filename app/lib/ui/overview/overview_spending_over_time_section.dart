import 'package:flutter/material.dart';

import 'package:spendwise/ui/common/charts/month_bar_chart.dart';
import 'package:spendwise/ui/common/charts/month_bars.dart';
import 'package:spendwise/ui/common/feedback/loading_skeleton.dart';
import 'package:spendwise/ui/common/sheets/tray.dart';
import 'package:spendwise/ui/overview/overview_constants.dart';
import 'package:spendwise/ui/overview/overview_rows.dart';
import 'package:spendwise/ui/overview/overview_spending_over_time_mapping.dart';
import 'package:spendwise/ui/overview/overview_view_model.dart';

// MARK: - Tray

class SpendingOverTimeTray extends StatelessWidget {
  const SpendingOverTimeTray({
    super.key,
    required this.spendingOverTime,
    required this.failed,
    required this.viewModel,
  });

  final OverviewSpendingOverTime? spendingOverTime;
  final bool failed;
  final OverviewViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final spendingOverTime = this.spendingOverTime;
    final Widget content;
    if (failed) {
      content = OverviewLoadError(
        message: overviewSpendingOverTimeErrorTitle,
        onRetry: viewModel.retryReads,
      );
    } else if (spendingOverTime == null) {
      content = const LoadingSkeleton();
    } else {
      content = SpendingOverTimeContent(
        spendingOverTime: spendingOverTime,
        onOpenTrends: viewModel.requestTrends,
      );
    }
    final title = spendingOverTime?.rangeTitle ?? overviewSpendingOverTimeTitle;
    return SizedBox(
      width: overviewFullWidth,
      child: Tray(title: title, child: content),
    );
  }
}

// MARK: - Content

class SpendingOverTimeContent extends StatelessWidget {
  const SpendingOverTimeContent({
    super.key,
    required this.spendingOverTime,
    required this.onOpenTrends,
  });

  final OverviewSpendingOverTime spendingOverTime;
  final VoidCallback onOpenTrends;

  @override
  Widget build(BuildContext context) {
    final body = spendingOverTime.isEmpty
        ? const OverviewEmptyCopy(overviewSpendingOverTimeEmpty)
        : SpendingOverTimeChart(months: spendingOverTime.months);
    final link = OverviewLinkAction(
      label: overviewSpendingOverTimeTrendsLink,
      onPressed: onOpenTrends,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [body, link],
    );
  }
}

// MARK: - Chart

class SpendingOverTimeChart extends StatelessWidget {
  const SpendingOverTimeChart({super.key, required this.months});

  final List<OverviewSpendingMonth> months;

  @override
  Widget build(BuildContext context) {
    final columns = [
      for (final month in months)
        MonthBarColumn(
          slot: MonthBarSlot(value: month.value),
          label: month.label,
          semanticLabel: month.semanticLabel,
        ),
    ];
    return SizedBox(
      width: overviewFullWidth,
      child: MonthBarChart(columns: columns),
    );
  }
}
