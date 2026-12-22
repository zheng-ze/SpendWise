import 'package:material_ui/material_ui.dart';

import 'package:spendwise/ui/common/base/section_state.dart';
import 'package:spendwise/ui/common/charts/month_bar_chart.dart';
import 'package:spendwise/ui/common/charts/month_bars.dart';
import 'package:spendwise/ui/common/feedback/loading_skeleton.dart';
import 'package:spendwise/ui/common/sheets/tray.dart';
import 'package:spendwise/ui/overview/overview_constants.dart';
import 'package:spendwise/ui/overview/overview_rows.dart';
import 'package:spendwise/ui/overview/overview_spending_over_time_mapping.dart';
import 'package:spendwise/ui/overview/overview_view_model.dart';

class SpendingOverTimeTray extends StatelessWidget {
  const new({
    required this.spendingOverTime,
    required this.viewModel,
    super.key,
  });

  final SectionState<OverviewSpendingOverTime> spendingOverTime;
  final OverviewViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final content = switch (spendingOverTime) {
      SectionFailed() => OverviewLoadError(
        message: overviewSpendingOverTimeErrorTitle,
        onRetry: viewModel.retryReads,
      ),
      SectionLoading() => const LoadingSkeleton(),
      SectionReady(:final value) => SpendingOverTimeContent(
        spendingOverTime: value,
        onOpenTrends: viewModel.requestTrends,
      ),
    };
    final title =
        spendingOverTime.valueOrNull?.rangeTitle ??
        overviewSpendingOverTimeTitle;
    return SizedBox(
      width: overviewFullWidth,
      child: Tray(title: title, child: content),
    );
  }
}

class SpendingOverTimeContent extends StatelessWidget {
  const new({
    required this.spendingOverTime,
    required this.onOpenTrends,
    super.key,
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

class SpendingOverTimeChart extends StatelessWidget {
  const new({required this.months, super.key});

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
