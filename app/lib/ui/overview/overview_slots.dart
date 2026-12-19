import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:spendwise/boot/providers.dart';
import 'package:spendwise/ui/common/base/section_binding.dart';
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
import 'package:spendwise/ui/overview/overview_section_providers.dart';
import 'package:spendwise/ui/overview/overview_spending_over_time_section.dart';
import 'package:spendwise/ui/overview/overview_subscriptions_section.dart';
import 'package:spendwise/ui/overview/overview_this_month_section.dart';
import 'package:spendwise/ui/overview/overview_today_section.dart';
import 'package:spendwise/ui/overview/overview_top_categories_section.dart';
import 'package:spendwise/ui/overview/overview_view_model.dart';
import 'package:spendwise/ui/overview/overview_week_so_far_section.dart';

typedef OverviewSlotBuilder = Widget Function(OverviewViewModel viewModel);

class OverviewCard {
  const OverviewCard({
    required this.title,
    required this.subtitle,
    required this.build,
    this.visible,
  });

  final String title;
  final String subtitle;
  final OverviewSlotBuilder build;

  /// When set and false, the card is left out of the grid.
  final ProviderListenable<bool>? visible;
}

final _insightsVisible = Provider.autoDispose<bool>(
  (ref) => !ref.watch(overviewInsightsSettledEmptyProvider),
);

final _attentionVisible = Provider.autoDispose<bool>(
  (ref) => ref.watch(overviewAttentionProvider) != null,
);

final _cards = {
  for (final kind in OverviewWidgetKind.values) kind: _cardFor(kind),
};

OverviewCard? overviewCardFor(OverviewWidgetKind kind) => _cards[kind];

OverviewCard _cardFor(OverviewWidgetKind kind) => switch (kind) {
  OverviewWidgetKind.today => OverviewCard(
    title: overviewTodayTitle,
    subtitle: overviewTodaySubtitle,
    build: (viewModel) => _TodaySlot(viewModel: viewModel),
  ),
  OverviewWidgetKind.recentEntries => OverviewCard(
    title: overviewRecentTitle,
    subtitle: overviewRecentSubtitle,
    build: (viewModel) => SectionBinding(
      provider: overviewRecentProvider,
      builder: (recent) => RecentTray(recent: recent, viewModel: viewModel),
    ),
  ),
  OverviewWidgetKind.cardStatement => OverviewCard(
    title: overviewCardStatementTitle,
    subtitle: overviewCardStatementSubtitle,
    build: (viewModel) => SectionBinding(
      provider: overviewCardStatementsProvider,
      builder: (rows) => CardStatementTray(rows: rows.valueOrNull),
    ),
  ),
  OverviewWidgetKind.comingUp => OverviewCard(
    title: overviewComingUpTitle,
    subtitle: overviewComingUpSubtitle,
    build: (viewModel) => SectionBinding(
      provider: overviewUpcomingProvider,
      builder: (upcoming) =>
          ComingUpTray(upcoming: upcoming, onRetry: viewModel.retryReads),
    ),
  ),
  OverviewWidgetKind.thisMonth => OverviewCard(
    title: overviewThisMonthTitle,
    subtitle: overviewThisMonthSubtitle,
    build: (viewModel) => SectionBinding(
      provider: overviewThisMonthProvider,
      builder: (month) =>
          ThisMonthTray(month: month, onRetry: viewModel.retryReads),
    ),
  ),
  OverviewWidgetKind.budgetWatch => OverviewCard(
    title: overviewBudgetWatchTitle,
    subtitle: overviewBudgetWatchSubtitle,
    build: (viewModel) => SectionBinding(
      provider: overviewBudgetWatchProvider,
      builder: (budgetWatch) =>
          BudgetWatchTray(budgetWatch: budgetWatch, viewModel: viewModel),
    ),
  ),
  OverviewWidgetKind.insights => OverviewCard(
    title: overviewInsightsTitle,
    subtitle: overviewInsightsSubtitle,
    visible: _insightsVisible,
    build: (viewModel) => SectionBinding(
      provider: overviewInsightsProvider,
      builder: (insights) =>
          InsightsTray(insights: insights, viewModel: viewModel),
    ),
  ),
  OverviewWidgetKind.weekSoFar => OverviewCard(
    title: overviewWeekSoFarTitle,
    subtitle: overviewWeekSoFarSubtitle,
    build: (viewModel) => SectionBinding(
      provider: overviewWeekSoFarProvider,
      builder: (weekSoFar) =>
          WeekSoFarTray(weekSoFar: weekSoFar, viewModel: viewModel),
    ),
  ),
  OverviewWidgetKind.topCategories => OverviewCard(
    title: overviewTopCategoriesTitle,
    subtitle: overviewTopCategoriesSubtitle,
    build: (viewModel) => SectionBinding(
      provider: overviewTopCategoriesProvider,
      builder: (topCategories) =>
          TopCategoriesTray(topCategories: topCategories, viewModel: viewModel),
    ),
  ),
  OverviewWidgetKind.spendingOverTime => OverviewCard(
    title: overviewSpendingOverTimeTitle,
    subtitle: overviewSpendingOverTimeSubtitle,
    build: (viewModel) => SectionBinding(
      provider: overviewSpendingOverTimeProvider,
      builder: (spendingOverTime) => SpendingOverTimeTray(
        spendingOverTime: spendingOverTime,
        viewModel: viewModel,
      ),
    ),
  ),
  OverviewWidgetKind.accountBalances => OverviewCard(
    title: overviewAccountBalancesTitle,
    subtitle: overviewAccountBalancesSubtitle,
    build: (viewModel) => Consumer(
      builder: (context, ref, _) => AccountBalancesTray(
        rows: ref.watch(overviewAccountBalancesProvider),
        onChoose: viewModel.requestAccountPicker,
      ),
    ),
  ),
  OverviewWidgetKind.savingsPocket => OverviewCard(
    title: overviewSavingsPocketTitle,
    subtitle: overviewSavingsPocketSubtitle,
    build: (viewModel) => Consumer(
      builder: (context, ref, _) => SavingsPocketTray(
        pocket: ref.watch(overviewSavingsPocketProvider),
        onChoose: viewModel.requestPocketPicker,
      ),
    ),
  ),
  OverviewWidgetKind.safeToSpend => OverviewCard(
    title: overviewSafeToSpendTitle,
    subtitle: overviewSafeToSpendSubtitle,
    build: (viewModel) => SectionBinding(
      provider: overviewSafeToSpendProvider,
      builder: (safeToSpend) => OverviewSafeToSpendTray(
        safeToSpend: safeToSpend,
        onViewComingUp: viewModel.requestPlans,
        onRetry: viewModel.retryReads,
      ),
    ),
  ),
  OverviewWidgetKind.paceVsUsual => OverviewCard(
    title: overviewPaceTitle,
    subtitle: overviewPaceSubtitle,
    build: (viewModel) => SectionBinding(
      provider: overviewPaceProvider,
      builder: (pace) => PaceVsUsualTray(pace: pace, viewModel: viewModel),
    ),
  ),
  OverviewWidgetKind.subscriptions => OverviewCard(
    title: overviewSubscriptionsTitle,
    subtitle: overviewSubscriptionsSubtitle,
    build: (viewModel) => SectionBinding(
      provider: overviewSubscriptionsProvider,
      builder: (subscriptions) =>
          SubscriptionsTray(subscriptions: subscriptions, viewModel: viewModel),
    ),
  ),
  OverviewWidgetKind.needsAttention => OverviewCard(
    title: overviewAttentionTitle,
    subtitle: overviewAttentionSubtitle,
    visible: _attentionVisible,
    build: (viewModel) => Consumer(
      builder: (context, ref, _) {
        final attention = ref.watch(overviewAttentionProvider);
        if (attention == null) return const SizedBox.shrink();
        return AttentionTray(attention: attention, viewModel: viewModel);
      },
    ),
  ),
};

class _TodaySlot extends ConsumerWidget {
  const _TodaySlot({required this.viewModel});

  final OverviewViewModel viewModel;

  @override
  Widget build(BuildContext context, WidgetRef ref) => TodayTray(
    today: ref.watch(overviewTodayProvider),
    day: ref.watch(todayProvider),
    recorded: ref.watch(overviewRecordedTodayProvider),
    viewModel: viewModel,
  );
}

Widget? overviewSlotFor(
  OverviewWidgetKind kind, {
  required WidgetRef ref,
  required OverviewViewModel viewModel,
}) {
  final card = overviewCardFor(kind);
  if (card == null) return null;
  final visible = card.visible;
  if (visible != null && !ref.watch(visible)) return null;
  return card.build(viewModel);
}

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
