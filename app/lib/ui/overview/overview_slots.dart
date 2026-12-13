import 'package:flutter/material.dart';

import 'package:spendwise/ui/overview/overview_account_balances_section.dart';
import 'package:spendwise/ui/overview/overview_attention_section.dart';
import 'package:spendwise/ui/overview/overview_budget_watch_section.dart';
import 'package:spendwise/ui/overview/overview_card_statement_section.dart';
import 'package:spendwise/ui/overview/overview_coming_up_section.dart';
import 'package:spendwise/ui/overview/overview_constants.dart';
import 'package:spendwise/ui/overview/overview_insights_section.dart';
import 'package:spendwise/ui/overview/overview_pace_section.dart';
import 'package:spendwise/ui/overview/overview_preference_types.dart';
import 'package:spendwise/ui/overview/overview_recent_section.dart';
import 'package:spendwise/ui/overview/overview_safe_to_spend_section.dart';
import 'package:spendwise/ui/overview/overview_savings_pocket_section.dart';
import 'package:spendwise/ui/overview/overview_spending_over_time_section.dart';
import 'package:spendwise/ui/overview/overview_subscriptions_section.dart';
import 'package:spendwise/ui/overview/overview_this_month_section.dart';
import 'package:spendwise/ui/overview/overview_today_section.dart';
import 'package:spendwise/ui/overview/overview_top_categories_section.dart';
import 'package:spendwise/ui/overview/overview_view_model.dart';
import 'package:spendwise/ui/overview/overview_week_so_far_section.dart';

typedef OverviewSlotBuilder = Widget? Function(
  OverviewViewState viewState,
  OverviewViewModel viewModel,
);

class OverviewCard {
  const OverviewCard({
    required this.title,
    required this.subtitle,
    required this.build,
  });

  final String title;
  final String subtitle;
  final OverviewSlotBuilder build;
}

OverviewCard? overviewCardFor(OverviewWidgetKind kind) => switch (kind) {
  OverviewWidgetKind.today => OverviewCard(
    title: overviewTodayTitle,
    subtitle: overviewTodaySubtitle,
    build: (viewState, viewModel) =>
        TodayTray(viewState: viewState, viewModel: viewModel),
  ),
  OverviewWidgetKind.recentEntries => OverviewCard(
    title: overviewRecentTitle,
    subtitle: overviewRecentSubtitle,
    build: (viewState, viewModel) =>
        RecentTray(rows: viewState.recent, viewModel: viewModel),
  ),
  OverviewWidgetKind.cardStatement => OverviewCard(
    title: overviewCardStatementTitle,
    subtitle: overviewCardStatementSubtitle,
    build: (viewState, viewModel) =>
        CardStatementTray(rows: viewState.cardStatements),
  ),
  OverviewWidgetKind.comingUp => OverviewCard(
    title: overviewComingUpTitle,
    subtitle: overviewComingUpSubtitle,
    build: (viewState, viewModel) => ComingUpTray(rows: viewState.upcoming),
  ),
  OverviewWidgetKind.thisMonth => OverviewCard(
    title: overviewThisMonthTitle,
    subtitle: overviewThisMonthSubtitle,
    build: (viewState, viewModel) => ThisMonthTray(
      month: viewState.thisMonth,
      failed: viewState.thisMonthFailed,
      onRetry: viewModel.retryReads,
    ),
  ),
  OverviewWidgetKind.budgetWatch => OverviewCard(
    title: overviewBudgetWatchTitle,
    subtitle: overviewBudgetWatchSubtitle,
    build: (viewState, viewModel) => BudgetWatchTray(
      rows: viewState.budgetWatch,
      headline: viewState.budgetWatchHeadline,
      failed: viewState.budgetWatchFailed,
      viewModel: viewModel,
    ),
  ),
  OverviewWidgetKind.insights => OverviewCard(
    title: overviewInsightsTitle,
    subtitle: overviewInsightsSubtitle,
    build: _insightsSlot,
  ),
  OverviewWidgetKind.weekSoFar => OverviewCard(
    title: overviewWeekSoFarTitle,
    subtitle: overviewWeekSoFarSubtitle,
    build: (viewState, viewModel) => WeekSoFarTray(
      weekSoFar: viewState.weekSoFar,
      failed: viewState.weekSoFarFailed,
      viewModel: viewModel,
    ),
  ),
  OverviewWidgetKind.topCategories => OverviewCard(
    title: overviewTopCategoriesTitle,
    subtitle: overviewTopCategoriesSubtitle,
    build: (viewState, viewModel) => TopCategoriesTray(
      topCategories: viewState.topCategories,
      failed: viewState.topCategoriesFailed,
      viewModel: viewModel,
    ),
  ),
  OverviewWidgetKind.spendingOverTime => OverviewCard(
    title: overviewSpendingOverTimeTitle,
    subtitle: overviewSpendingOverTimeSubtitle,
    build: (viewState, viewModel) => SpendingOverTimeTray(
      spendingOverTime: viewState.spendingOverTime,
      failed: viewState.spendingOverTimeFailed,
      viewModel: viewModel,
    ),
  ),
  OverviewWidgetKind.accountBalances => OverviewCard(
    title: overviewAccountBalancesTitle,
    subtitle: overviewAccountBalancesSubtitle,
    build: (viewState, viewModel) => AccountBalancesTray(
      rows: viewState.accountBalances,
      onChoose: viewModel.requestAccountPicker,
    ),
  ),
  OverviewWidgetKind.savingsPocket => OverviewCard(
    title: overviewSavingsPocketTitle,
    subtitle: overviewSavingsPocketSubtitle,
    build: (viewState, viewModel) => SavingsPocketTray(
      pocket: viewState.savingsPocket,
      onChoose: viewModel.requestPocketPicker,
    ),
  ),
  OverviewWidgetKind.safeToSpend => OverviewCard(
    title: overviewSafeToSpendTitle,
    subtitle: overviewSafeToSpendSubtitle,
    build: (viewState, viewModel) => OverviewSafeToSpendTray(
      state: viewState.safeToSpend,
      onViewComingUp: viewModel.requestPlans,
    ),
  ),
  OverviewWidgetKind.paceVsUsual => OverviewCard(
    title: overviewPaceTitle,
    subtitle: overviewPaceSubtitle,
    build: (viewState, viewModel) => PaceVsUsualTray(
      pace: viewState.paceVsUsual,
      failed: viewState.paceVsUsualFailed,
      viewModel: viewModel,
    ),
  ),
  OverviewWidgetKind.subscriptions => OverviewCard(
    title: overviewSubscriptionsTitle,
    subtitle: overviewSubscriptionsSubtitle,
    build: (viewState, viewModel) => SubscriptionsTray(
      subscriptions: viewState.subscriptions,
      viewModel: viewModel,
    ),
  ),
  OverviewWidgetKind.needsAttention => OverviewCard(
    title: overviewAttentionTitle,
    subtitle: overviewAttentionSubtitle,
    build: _attentionSlot,
  ),
};

Widget? _insightsSlot(
  OverviewViewState viewState,
  OverviewViewModel viewModel,
) {
  if (viewState.insightsSettledEmpty) return null;
  return InsightsTray(
    insights: viewState.insights,
    failed: viewState.insightsFailed,
    viewModel: viewModel,
  );
}

Widget? _attentionSlot(
  OverviewViewState viewState,
  OverviewViewModel viewModel,
) {
  final attention = viewState.attention;
  if (attention == null) return null;
  return AttentionTray(attention: attention, viewModel: viewModel);
}

Widget? overviewSlotFor(
  OverviewWidgetKind kind, {
  required OverviewViewState viewState,
  required OverviewViewModel viewModel,
}) => overviewCardFor(kind)?.build(viewState, viewModel);

final overviewCardKinds = [
  for (final kind in OverviewWidgetKind.values)
    if (overviewCardFor(kind) != null) kind,
];

List<OverviewWidgetKind> overviewWidgetsOrDefault(
  List<OverviewWidgetKind> stored,
) {
  final hasCard = stored.any(overviewCardKinds.contains);
  return hasCard ? stored : DisplayPreferences.defaults.overviewWidgets;
}
