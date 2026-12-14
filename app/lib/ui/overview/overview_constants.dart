import 'package:flutter/material.dart';

// MARK: - Layout

const overviewPagePadding = EdgeInsets.fromLTRB(14, 12, 14, 14);

const overviewTrayGap = 10.0;

const overviewFullWidth = double.infinity;

const overviewSingleColumnCount = 1;

const overviewDesktopColumnCount = 2;

const overviewWideColumnCount = 3;

const overviewCardSpan = 1;

const overviewDesktopWideWindowWidth = 1250.0;

const overviewMinimumColumnWidth = 220.0;

// MARK: - Rows

const overviewRowVerticalPadding = 7.0;

const overviewRowTrailingGap = 9.0;

// MARK: - Top categories

const overviewTopCategoryIconSize = 18.0;

const overviewTopCategoryIconGap = 8.0;

const overviewTopCategoryBarHeight = 6.0;

const overviewTopCategoryBarTopGap = 6.0;

const overviewTopCategoryCaptionGap = 4.0;

const overviewBudgetWatchHeadlineGap = 4.0;

// MARK: - Links

const overviewLinkTopPadding = 8.0;

const overviewLinkIconSize = 14.0;

const overviewLinkChevron = Icons.chevron_right;

// MARK: - Copy

const overviewTitle = 'Overview';

const overviewTodayTitle = 'Today';

const overviewTodaySubtitle = 'Spending and daily guide';

const overviewThisMonthSubtitle = 'Spent, income and net so far';

const overviewRecentSubtitle = 'Your latest entries';

const overviewComingUpSubtitle =
    'Plans, entries dated ahead and statement cuts';

const overviewRecentTitle = 'Recent entries';

const overviewRecentEmpty = 'Your entries will appear here.';

const overviewHistoryLink = 'View History';

const overviewComingUpTitle = 'Coming up';

const overviewComingUpWindow = 'Next 6 weeks';

const overviewComingUpEmpty = 'No known dates in the next six weeks.';

const overviewTodayCaption = 'Today / ';

const overviewTodayErrorTitle = "Couldn't load today's spending";

const overviewNothingToday = 'Nothing recorded today';

const overviewGuideLabel = 'Daily guide: about ';

const overviewCapCaptionPrefix = 'From your ';

const overviewCapCaptionSuffix = ' monthly cap.';

const overviewNoCapCaption = 'Set a monthly cap to see a daily guide.';

const overviewNoCapLink = 'Set a monthly cap';

const overviewStatementSymbol = 'credit_card';

const overviewThisMonthTitle = 'This month';

const overviewThisMonthEmpty = 'No entries this month';

const overviewThisMonthErrorTitle = "Couldn't load this month's totals";

const overviewThisMonthSpentLabel = 'Spent';

const overviewThisMonthIncomeLabel = 'Income';

const overviewThisMonthNetLabel = 'Net';

const overviewBudgetWatchTitle = 'Budget watch';

const overviewBudgetWatchSubtitle = 'Your top budgets this month';

const overviewBudgetWatchViewLink = 'View budgets';

const overviewBudgetWatchEmpty = 'No budgets yet.';

const overviewBudgetWatchAddLink = 'Add a budget';

const overviewBudgetWatchErrorTitle = "Couldn't load your budgets";

const overviewBudgetWatchHeadlineNone =
    'No budgets on course to go over this month.';

const overviewBudgetWatchHeadlineOne =
    '1 budget on course to go over this month.';

const overviewBudgetWatchHeadlineManySuffix =
    ' budgets on course to go over this month.';

const overviewInsightsTitle = 'Insights';

const overviewInsightsSubtitle = 'Categories that differ from your usual start';

const overviewInsightsErrorTitle = "Couldn't load your insights";

const overviewTopCategoriesTitle = 'Top categories';

const overviewTopCategoriesSubtitle = 'Your largest spending this month';

const overviewTopCategoriesEmpty = 'No spending yet';

const overviewTopCategoriesTrendsLink = 'Open Trends';

const overviewTopCategoriesErrorTitle = "Couldn't load your top categories";

const overviewSpendingOverTimeTitle = 'Spending over time';

const overviewSpendingOverTimeSubtitle =
    'Your monthly totals for the past year';

const overviewSpendingOverTimeEmpty =
    'Your monthly totals appear here once you record spending.';

const overviewSpendingOverTimeTrendsLink = 'Open Trends';

const overviewSpendingOverTimeErrorTitle = "Couldn't load your monthly totals";

const overviewWeekSoFarTitle = 'Week so far';

const overviewWeekSoFarSubtitle = 'This week compared with usual';

const overviewWeekSoFarErrorTitle = "Couldn't load this week's spending";

const overviewRecentErrorTitle = "Couldn't load your recent entries";

const overviewComingUpErrorTitle = "Couldn't load what is coming up";

const overviewSafeToSpendErrorTitle = "Couldn't load your safe to spend";

const overviewSubscriptionsErrorTitle = "Couldn't load your subscriptions";

const overviewCardStatementTitle = 'Card statement';

const overviewCardStatementSubtitle = 'What you owe before each statement cut';

const overviewCardStatementEmpty = 'No card statements to pay.';

const overviewCardStatementPayableLabel = 'Payable';

const overviewCardStatementCyclePrefix = 'This cycle ';

const overviewAccountBalancesTitle = 'Account balances';

const overviewAccountBalancesSubtitle = 'Balances of the accounts you choose';

const overviewAccountBalancesEmpty = 'Choose the accounts to show here.';

const overviewAccountBalancesChooseLink = 'Choose an account';

const overviewAccountBalancesChangeLink = 'Change accounts';

const overviewSavingsPocketTitle = 'Savings pocket';

const overviewSavingsPocketSubtitle = 'The balance of a pocket you choose';

const overviewSavingsPocketChooseLink = 'Choose a pocket';

const overviewSavingsPocketChangeLink = 'Change pocket';

const overviewSavingsPocketTargetHint = 'Set a target to see your progress.';

const overviewHistoryNeededTitle = 'More daily history needed.';

const overviewInsightsHistoryNeededBody =
    'Keep adding entries to compare the same days in earlier months.';

const overviewWeekHistoryNeededBody =
    'Record more entries over the last three weeks to compare this week fairly.';

const overviewEditAction = 'Edit Overview';

const overviewEditDone = 'Done';

const overviewEditIntro =
    'Choose what belongs on your home. Notices stay visible when needed.';

const overviewEditShownLabel = 'Shown on Overview';

const overviewEditHiddenLabel = 'Hidden';

const overviewEditShownHint = 'Drag a widget here to show it.';

const overviewEditHiddenHint = 'Drag a widget here to hide it.';

const overviewEditRestore = 'Restore default';

const overviewAccountPickerTitle = 'Choose accounts';

const overviewPocketPickerTitle = 'Choose a pocket';

// MARK: - Safe to spend

const overviewSafeToSpendTitle = 'Safe to spend';

const overviewSafeToSpendSubtitle = 'How much can I spend safely?';

const overviewSafeToSpendSpendableLabel = 'Spendable balance';

const overviewSafeToSpendCardsOwedLabel = 'Cards owed';

const overviewSafeToSpendPlannedOutflowsLabel = 'Planned outflows';

const overviewSafeToSpendComingUpLink = 'View Coming up';

const overviewSafeToSpendNoAccountLine =
    'Add a checking or savings account to see Safe to spend.';

const overviewSafeToSpendNoteCards = 'Card balances count as committed';

const overviewSafeToSpendNoteUntil = '. Until the ';

const overviewSafeToSpendNoteSalary = ' salary; savings pockets stay out.';

const overviewSafeToSpendNoteNoSalary = '; savings pockets stay out.';

// MARK: - Pace vs usual

const overviewPaceMinimumTop = 1.0;

const overviewPaceTitle = 'Pace vs usual';

const overviewPaceSubtitle = 'Am I ahead of or behind a usual month?';

const overviewPaceHistoryNeededTitle = 'More complete months needed.';

const overviewPaceHistoryNeededBody =
    'Record spending across complete months to compare this month with a usual one.';

const overviewPaceAheadSuffix = ' ahead of usual';

const overviewPaceBehindSuffix = ' behind usual';

const overviewPaceErrorTitle = "Couldn't load this month's pace";

const overviewPaceUsualLegend = 'Usual month';

const overviewPaceSoFarLegendSuffix = ' so far';

// MARK: - Subscriptions

const overviewSubscriptionsTitle = 'Subscriptions';

const overviewSubscriptionsSubtitle = 'What recurring charges are coming?';

const overviewSubscriptionsEmptyTitle = 'No recurring plans yet.';

const overviewSubscriptionsAddPlanLabel = 'Add a plan';

const overviewSubscriptionsTotalLabel = 'Monthly total';

const overviewSubscriptionsNextLabel = 'Next two charges';

// MARK: - Needs attention

const overviewAttentionTitle = 'Needs attention';

const overviewAttentionSubtitle = 'What needs your action?';

const overviewAttentionOneItem = '1 item';

const overviewAttentionItemsSuffix = ' items';

const overviewAttentionChooseCategory = 'Choose category';

const overviewAttentionRowLimit = 3;

const overviewCaptionSeparator = ' / ';
