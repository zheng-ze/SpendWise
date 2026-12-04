import 'package:flutter/material.dart';

import 'package:spendwise/ui/common/feedback/loading_skeleton.dart';
import 'package:spendwise/ui/common/sheets/tray.dart';
import 'package:spendwise/ui/overview/overview_constants.dart';
import 'package:spendwise/ui/overview/overview_coming_up_section.dart';
import 'package:spendwise/ui/overview/overview_rows.dart';
import 'package:spendwise/ui/overview/overview_subscriptions_mapping.dart';
import 'package:spendwise/ui/overview/overview_this_month_section.dart';
import 'package:spendwise/ui/overview/overview_view_model.dart';
import 'package:spendwise/ui/theme/spendwise_text.dart';

// MARK: - Tray

class SubscriptionsTray extends StatelessWidget {
  const SubscriptionsTray({
    super.key,
    required this.subscriptions,
    required this.failed,
    required this.viewModel,
  });

  final OverviewSubscriptions? subscriptions;
  final bool failed;
  final OverviewViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final current = subscriptions;
    final Widget content;
    if (failed) {
      content = OverviewLoadError(
        message: overviewSubscriptionsErrorTitle,
        onRetry: viewModel.retryReads,
      );
    } else if (current == null) {
      content = const LoadingSkeleton();
    } else {
      content = switch (current) {
        OverviewSubscriptionsEmpty() => _SubscriptionsEmpty(
          onAddPlan: viewModel.requestAddPlan,
        ),
        final OverviewSubscriptionsAvailable available => SubscriptionsContent(
          subscriptions: available,
        ),
      };
    }
    return SizedBox(
      width: overviewFullWidth,
      child: Tray(title: overviewSubscriptionsTitle, child: content),
    );
  }
}

// MARK: - Empty

class _SubscriptionsEmpty extends StatelessWidget {
  const _SubscriptionsEmpty({required this.onAddPlan});

  final VoidCallback onAddPlan;

  @override
  Widget build(BuildContext context) {
    final link = OverviewLinkAction(
      label: overviewSubscriptionsAddPlanLabel,
      onPressed: onAddPlan,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const OverviewEmptyCopy(overviewSubscriptionsEmptyTitle),
        link,
      ],
    );
  }
}

// MARK: - Content

class SubscriptionsContent extends StatelessWidget {
  const SubscriptionsContent({super.key, required this.subscriptions});

  final OverviewSubscriptionsAvailable subscriptions;

  static const _countTopGap = 4.0;
  static const _nextLabelTopGap = 12.0;
  static const _nextLabelBottomGap = 4.0;

  @override
  Widget build(BuildContext context) {
    final rows = subscriptions.rows;
    final total = ThisMonthFigureRow(
      label: overviewSubscriptionsTotalLabel,
      value: subscriptions.monthlyTotal,
      color: context.colors.text,
    );
    final nextLabel = Text(
      overviewSubscriptionsNextLabel,
      style: context.text.body.copyWith(fontWeight: SpendWiseText.semibold),
    );
    final rowList = Column(
      children: [
        for (final (index, row) in rows.indexed)
          OverviewRowFrame(
            isLast: index == rows.length - 1,
            child: UpcomingRowContent(row: row),
          ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        total,
        const SizedBox(height: _countTopGap),
        OverviewEmptyCopy(subscriptions.planCountLabel),
        const SizedBox(height: _nextLabelTopGap),
        nextLabel,
        const SizedBox(height: _nextLabelBottomGap),
        rowList,
      ],
    );
  }
}
