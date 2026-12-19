# Overview UI

Last reconciled: 2026-12-14

## Feature overview

The Overview screen renders `DisplayPreferences.overviewWidgets` in stored order, one slot per
`OverviewWidgetKind`, below the header. `OverviewSlotGrid` reads the list through
`displayPreferencesProvider`, passes it through `overviewWidgetsOrDefault` and lays the slots that map to a card out as a waterfall (masonry) in a
column grid. Columns, and cards stacked within a column, are separated by the named 10 dp tray gap
(`overviewTrayGap`). The grid has one column on phone and three
columns on open. On desktop it has three columns when the window is 1250 dp wide or more
and two columns below that. Open and desktop drop to one column while the shell presents Overview as
`ShellPagePresentation.singleColumn`, which happens whenever an AppSheet covers the shell: Add entry,
Edit entry opened from a Recent row, or any other sheet over the shell. Every layout also drops to one
column when a column would be narrower than 220 dp. The grid measures that width itself through a
`LayoutBuilder`, after the sidebar, the open rail gutter, the page padding and any split. The window
width that selects the desktop threshold is `MediaQuery.sizeOf(context).width`, the logical width of
the whole window, not the width of the content pane. `overviewColumnCount` in
`overview_grid_placement.dart` is the pure rule that combines these inputs.

Every card spans one column. `overviewColumnSpan` returns `overviewCardSpan` (1) for every kind.
Placement clamps a span to the column count. Cards keep
their natural height and are taken in stored order. `placeOverviewCard` puts each card at the top of
the shortest column, leftmost on a tie, so no empty space is left above a card. With one column every
card stacks in stored order. Only kinds whose builder returns a widget take part in placement. The default list is Needs attention, Today, This month, Recent entries, Card statement, Coming up, Account balances, Budget watch,
Insights, Spending over time, Savings pocket, Week so far, Safe to spend, Pace vs usual and
Subscriptions. `overviewCardFor` (`overview_slots.dart`) is the single kind-to-card
mapping: `_cardFor` is an exhaustive switch with no default, and the cards are built once into a map that
`overviewCardFor` reads, so a grid rebuild allocates no cards. Each `OverviewCard` carries a `title`, a `subtitle`
and the `build` function that creates the widget; `OverviewSlotBuilder` returns a nullable `Widget`.
Sixteen kinds map to a card: `today`, `thisMonth`, `recentEntries`, `topCategories`, `cardStatement`,
`comingUp`, `accountBalances`, `budgetWatch`, `insights`, `spendingOverTime`, `savingsPocket`,
`weekSoFar`, `safeToSpend`, `paceVsUsual`, `subscriptions` and `needsAttention`. The last four are
appended after the existing twelve, with stable string codes of the same name. `needsAttention` is
first in the default list. Its `visible` provider is false while `overviewAttentionProvider` holds null, so
the card is hidden, with no empty state, when `LedgerState.attentionItems()` is empty. Every kind has a card, so the switch has no null arm today and a future kind without a card
would map to null and render nothing. `overviewSlotFor` is a thin wrapper over
`overviewCardFor` that returns the built widget or null, and `overviewCardKinds` lists the kinds that
have a card in enum declaration order as the Edit Overview catalogue.

The defaults fallback judges card kinds, not rendered output. When the stored list holds no card
kind, which with the current catalogue means the stored list is empty,
`overviewWidgetsOrDefault` returns `DisplayPreferences.defaults.overviewWidgets` and the grid renders
that list. A stored list with at least one card kind passes through unchanged and is never replaced even if
its cards render nothing. The stored value is not rewritten
when the screen renders; it changes only when the user taps Done in Edit Overview. A user who has
ever saved a display setting keeps the stored list, so the Card statement, Account balances, Budget watch, Insights, Spending over time, Savings pocket, Week so far,
Safe to spend, Pace vs usual, Subscriptions and Needs attention
defaults reach only installs that have never saved one. A stored list is never rewritten to add them,
so existing users add the new cards through Edit Overview.

The header carries an 'Edit Overview' action that opens the Edit Overview sheet, described in its own
section below. With the default list every section renders its own copy for an empty ledger, except
an available Insights card with no rows and a Needs attention card with no items, which render nothing. A section whose read has not settled
renders a `LoadingSkeleton`. The screen reads through `AnalysisQueries`, except that the Account balances rows are mapped from the
ledger state inside `OverviewNotifier`; widgets compute no
totals.

Notices sit in their own slot between the header and the widget grid. `OverviewNoticeSlot`
(`overview_notice_slot.dart`) renders one `NoticeCard` for each notice that `overviewNoticesProvider`
returns, in order, and renders nothing when there are none. A notice is not a widget kind. Its key is
`OverviewNoticeKind`, it is never stored in `overviewWidgets`, and Edit Overview neither lists nor hides
it. The slot is built only in the data state of `OverviewScreen`, so the loading and failure states show
no notices. Two kinds exist. The save notice (`saveRetrying`) appears while the store reports `retrying`
or `failedWillRetry`, with the title "Couldn't save changes", the body "Retrying." and no actions. The
plan notice (`planAttention`) summarizes the plans that `LedgerState.blockedPlans(today:)` reports as
blocked. One blocked plan gives the title "A plan needs attention" and the body "<name> missed <date>.",
where the date comes from `formatDayMonthLong`. Several blocked plans give the title "<n> plans need
attention" with no body. Review emits `OverviewPlansRequested` and Dismiss hides the notice, as described
under Module interactions and Gotchas. The pure composers in `overview_notices.dart` build these values,
and `OverviewNoticesNotifier` in `overview_notices_view_model.dart` recomposes them whenever the Ledger
changes, the save state changes, the day changes or the plan dismissals change.

## Key files

- `app/lib/ui/overview/overview_view_model.dart` - `OverviewViewModel` (abstract) and `OverviewNotifier`
  (`AsyncNotifier<DateTime>` with `LedgerBackedNotifier`, `overviewViewModelProvider`). The notifier
  owns the actions and the steps; its state is the day the screen shows, and building it proves the
  ledger and analysis reads are ready, so a failure surfaces once at the screen. There is no
  aggregate view state. `overview_steps.dart` holds the `OverviewStep` types and
  `overview_row_types.dart` holds `OverviewEntryRow`, `OverviewUpcomingRow`, `OverviewThisMonth`,
  `OverviewMonthFigures` and `OverviewBudgetWatch`, all `Equatable`.
- `app/lib/ui/overview/overview_section_providers.dart` - one `autoDispose` provider per section, each
  returning `SectionState<T>` (`app/lib/ui/common/base/section_state.dart`): `SectionLoading` renders
  the skeleton, `SectionReady(value)` the content and `SectionFailed` the failed copy with Retry. The
  analysis sections are `overviewTodayProvider`, `overviewRecentProvider`, `overviewUpcomingProvider`,
  `overviewThisMonthProvider`, `overviewBudgetWatchProvider`, `overviewInsightsProvider`,
  `overviewWeekSoFarProvider`, `overviewPaceProvider`, `overviewSubscriptionsProvider`,
  `overviewTopCategoriesProvider`, `overviewSpendingOverTimeProvider`, `overviewSafeToSpendProvider`
  and `overviewCardStatementsProvider`. The sections derived from the ledger alone are
  `overviewAccountBalancesProvider`, `overviewSavingsPocketProvider` and `overviewAttentionProvider`;
  they are always `SectionReady` and carry nullable values where the card has an empty state
  (`OverviewSavingsPocket?` null means the Choose state). `overviewRecordedTodayProvider` and
  `overviewInsightsSettledEmptyProvider` are derived flags. The mapping of each section lives in its
  own `overview_*_mapping.dart` file. `budgetWatch` fails when either the budgets or their forecasts
  read fails. The view model owns a
  `StepChannel<OverviewStep>` (`StepEmitter`) and no state carries a step; `requestHistory` emits `OverviewHistoryRequested`,
  `requestBudgets` emits `OverviewBudgetsRequested`, `requestTrends` emits `OverviewTrendsRequested`,
  `requestAccountPicker` emits `OverviewAccountPickerRequested`, `setChosenAccounts` saves the chosen set,
  `requestPocketPicker` emits `OverviewPocketPickerRequested`, `setSavingsPocket` saves the chosen pocket ID,
  `requestEditOverview` emits
  `OverviewEditOverviewRequested`, `openEntry` emits `OverviewEntryRequested`, `openBudget` emits
  `OverviewBudgetRequested`. `OverviewEntryRow.entryId`
  identifies the entry a Recent row opens. A rebuild neither emits nor re-delivers a step. `runNoticeAction` routes a
  notice button: `reviewPlans` emits `OverviewPlansRequested`, and `dismissPlans` records the dismissal
  of the plans blocked at that moment. `requestPlans` emits `OverviewPlansRequested` (shared with the
  notice), `requestAddPlan` emits `OverviewAddPlanRequested`. Safe to spend has no picker request and no
  setter, because the spendable set is derived. The view
  state also carries `safeToSpend` (`OverviewSafeToSpend?`), and `subscriptions` (`OverviewSubscriptions?`).
- `app/lib/ui/overview/overview_notice_slot.dart` - `OverviewNoticeSlot`, a `ConsumerWidget` that watches
  `overviewNoticesProvider`, renders one `NoticeCard` per notice keyed by its `OverviewNoticeKind`, and
  sends each card's action to `OverviewViewModel.runNoticeAction`.
- `app/lib/ui/overview/overview_notices.dart` - `OverviewNotice` (kind, title, body and the optional
  primary and secondary action with its label), `OverviewNoticeKind` (`saveRetrying`, `planAttention`),
  `OverviewNoticeAction` (`reviewPlans`, `dismissPlans`), `PlanNoticeKey` (the plan ID with its first
  missed date), the composers `overviewSaveNotice`, `overviewPlanNotice` and `overviewNotices`, and the
  copy constants.
- `app/lib/ui/overview/overview_notices_view_model.dart` - `OverviewNoticesNotifier` and
  `overviewNoticesProvider`, an `autoDispose` provider that watches the save state, `todayProvider` and
  the dismissals, and listens to the ready Ledger. `planNoticeDismissalsProvider` is a non-autoDispose
  in-memory set of `PlanNoticeKey` values, so it lasts until the app restarts.
- `app/lib/ui/overview/overview_screen.dart` - `OverviewScreen` and its header, which holds the 'Edit
  Overview' action wired to `requestEditOverview`; the body places
  `OverviewNoticeSlot` and then `OverviewSlotGrid` under the header. `OverviewScreen` takes `layoutMode` (default phone) and
  `presentation` (default full page) and passes both to the body, so direct fixtures keep the
  single-column stored-order behavior. The Recent entries tray (`overview_recent_section.dart`)
  ends in the shared `AppLinkButton` (action colour, trailing chevron) labelled 'View History', shown for nonempty, empty
  and section-loading rows.
- `app/lib/ui/overview/overview_slot_grid.dart` - `OverviewSlotGrid`, a `ConsumerWidget` that watches
  `overviewWidgets`, collects the present slots and reads the window width from `MediaQuery`. It
  returns a `LayoutBuilder` whose private `_OverviewSlotWaterfall` renders one `OverviewWaterfall` on
  every layout. Each slot is an `OverviewWaterfallSlot` keyed `ValueKey(kind)` with span
  `overviewColumnSpan(kind)`, which is 1 for every kind.
- `app/lib/ui/overview/overview_waterfall_layout.dart` - `OverviewWaterfall`, `OverviewWaterfallSlot`
  and `RenderOverviewWaterfall`. The render box lays each child out at the width of one column with an
  unbounded height, asks `OverviewWaterfallColumns` for the column and top from the real heights, and
  relayouts when a card height changes. An optional `rowGap` (default `gap`) sets only the vertical
  spacing between stacked cards.
- `app/lib/ui/overview/overview_grid_placement.dart` - the pure rules: `overviewColumnCount`,
  `overviewColumnSpan`, `placeOverviewCard` and `OverviewWaterfallColumns`, which owns the column-bottom
  bookkeeping. Their named constants
  (column counts, the card span, the 1250 dp desktop threshold and the 220 dp column floor) are in the Layout
  section of `overview_constants.dart`.
- `app/lib/ui/overview/overview_slots.dart` - `OverviewCard`, `overviewCardFor` (the single
  kind-to-card switch carrying title, subtitle and builder), `overviewSlotFor` (a thin wrapper
  over it), `overviewCardKinds` (the editor catalogue) and `overviewWidgetsOrDefault` (the seeding
  rule). `thisMonth` maps to `ThisMonthTray`, `cardStatement` maps to `CardStatementTray`, `budgetWatch` maps to `BudgetWatchTray`,
  `insights` maps to `InsightsTray`, `weekSoFar` maps to `WeekSoFarTray` and `topCategories` maps to
  `TopCategoriesTray`, and `spendingOverTime` maps to `SpendingOverTimeTray`. `OverviewCard.visible` is an
  optional provider: the `insights` card is hidden while `overviewInsightsSettledEmptyProvider` is
  true and `needsAttention` while `overviewAttentionProvider` holds null. Each card builds a
  `SectionBinding` (`app/lib/ui/common/base/section_binding.dart`) that watches only its own provider.
- `app/lib/ui/overview/overview_card_statement_mapping.dart` - the pure mapping `overviewCardStatements`
  from `PayableCard` to `OverviewCardStatementRow` (`cardName`, `payable`, `daysToCut`, `cutDate` and
  `cycleAmount`). It formats money, days and the cut date, and keeps the read's order.
- `app/lib/ui/overview/overview_card_statement_section.dart` - `CardStatementTray` (the card, with the
  skeleton, empty-line and rows states) and `CardStatementRow`, which has no tap target.
- `app/lib/ui/overview/overview_account_balances_mapping.dart` - the pure app-side mapping behind the
  Account balances card. It builds `OverviewBalanceRow` values (`id`, `name`, `total` and an optional
  `OverviewBalanceBreakdown` holding a `note` and `OverviewBalanceLine` values with a `label` and an
  `amount`) from `LedgerState` and the chosen IDs, builds the picker choices with
  `overviewAccountChoices`, and holds the pure toggle that adds or removes one ID from a draft set.
  It calls `Accounting.accountTotal` and `Accounting.balance` and adds no money logic to
  `packages/domain`.
- `app/lib/ui/overview/overview_account_balances_section.dart` - the Account balances card, a `Tray`
  that follows `CardStatementTray`. It shows the empty state or the rows, each in an `OverviewRowFrame`
  with no tap target, and ends in an `OverviewLinkAction`. It has no skeleton and no failed state.
- `app/lib/ui/overview/overview_account_picker_sheet.dart` - the multi-select 'Choose accounts' sheet,
  which `OverviewFlow` opens through `openAccountPicker`. It is described under Account balances.
- `app/lib/ui/overview/overview_savings_pocket_mapping.dart` - the pure Savings pocket mapping, with no
  Flutter widgets: `OverviewSavingsPocket` (`name`, `balance`), `OverviewPocketChoice` (`id`, `name`),
  `OverviewPocketGroup` (`accountID`, `accountName`, `pockets`), and the functions `overviewSavingsPocket`
  and `overviewPocketGroups`. It calls `Accounting.balance` and adds no money logic to `packages/domain`.
- `app/lib/ui/overview/overview_savings_pocket_section.dart` - `SavingsPocketTray`, the Savings pocket
  card, a `Tray` that follows `AccountBalancesTray`. It shows the Choose state or the chosen state, each
  ending in an `OverviewLinkAction`. It has no skeleton and no failed state.
- `app/lib/ui/overview/overview_pocket_picker_sheet.dart` - the single-select 'Choose a pocket' sheet,
  which `OverviewFlow` opens through `openPocketPicker`. It is described under Savings pocket.
- `app/lib/ui/overview/overview_safe_to_spend_mapping.dart` and `overview_safe_to_spend_section.dart` -
  the pure mapping (`OverviewSafeToSpendNoAccount`, `OverviewSafeToSpendFigures`, `overviewSafeToSpend`)
  and `OverviewSafeToSpendTray`, with its `OverviewSafeToSpendNoAccountContent` and
  `OverviewSafeToSpendFiguresContent` bodies.
- `app/lib/ui/overview/overview_pace_mapping.dart` and `overview_pace_section.dart` - the pure mapping
  (`OverviewPaceHistoryNeeded`, `OverviewPaceAvailable`, `OverviewPaceChart`) and `PaceVsUsualTray`,
  whose `PaceLineChart` is an `fl_chart` line chart.
- `app/lib/ui/overview/overview_attention_mapping.dart` and `overview_attention_section.dart` - the pure
  mapping from `LedgerState.attentionItems()` to `OverviewAttention` (a count label and at most
  `overviewAttentionRowLimit` rows of `OverviewEntryRow`, oldest first, each captioned with its day and
  the fix label "Choose category"), null when nothing needs attention, and `AttentionTray`, whose rows
  open Edit entry through `OverviewViewModel.openEntry`.
- `app/lib/boot/overview_preferences.dart` and `app/lib/ui/overview/overview_preference_types.dart` -
  the seams that keep the Overview UI from importing `settings/`: `chosenAccountIDsProvider`,
  `savingsPocketIDProvider` and `OverviewPreferences` (the two writes) for the view model, and a
  re-export of `DisplayPreferences` and `OverviewWidgetKind` for the slot mapping.
- `app/lib/ui/overview/overview_subscriptions_mapping.dart` and `overview_subscriptions_section.dart` -
  the pure mapping (`OverviewSubscriptionsEmpty`, `OverviewSubscriptionsAvailable`, whose rows reuse
  `OverviewUpcomingRow`) and `SubscriptionsTray`.
- `app/lib/ui/overview/overview_insights_mapping.dart` - the pure mapping from the reads to view
  types: `OverviewInsights` (`OverviewInsightsHistoryNeeded`, `OverviewInsightsAvailable`),
  `OverviewInsightRow` (`lead`, `amount`, `tail`, `amountKind`), `OverviewWeekSoFar`
  (`OverviewWeekHistoryNeeded`, `OverviewWeekAvailable`), and the functions `overviewInsights` and
  `overviewWeekSoFar`.
- `app/lib/ui/overview/overview_insights_section.dart` - `InsightsTray` (the card, with the failed,
  skeleton, history-needed and rows states) and `InsightRow`, a `Text.rich` line in an
  `OverviewRowFrame`.
- `app/lib/ui/overview/overview_week_so_far_section.dart` - `WeekSoFarTray` (the card, with the
  failed, skeleton, history-needed and content states) and `WeekSoFarContent` (range caption, total,
  optional comparison and usual note).
- `app/lib/ui/overview/overview_top_categories_mapping.dart` - the pure mapping `overviewTopCategories`
  from a `PeriodBreakdown`, the `LedgerState` and the month start to `OverviewTopCategories`
  (`caption` and `rows`). Each `OverviewTopCategoryRow` holds `name`, `symbolName`, `savedHex`,
  `amount` and `barRatio`. Row labels come from the shared `topCategoryLabel`
  (`app/lib/ui/transactions/top_categories_view_model.dart`), which the History Top categories
  projection also uses for the name, symbol and saved colour of a bucket.
- `app/lib/ui/overview/overview_top_categories_section.dart` - `TopCategoriesTray` (the card, with the
  failed, skeleton and content states), `TopCategoriesContent` (caption, rows or the empty copy, and
  the 'Open Trends' link), `TopCategoriesRows`, `OverviewTopCategoryRowView`, whose bar is the shared `ShareBar`
  (`app/lib/ui/common/charts/share_bar.dart`), also used by the History Top categories card.
  The bar colour comes from `CategoryPalette.resolve` with the stored `chartColours`.
- `app/lib/ui/overview/overview_spending_over_time_mapping.dart` - the pure mapping
  `overviewSpendingOverTime` from a `MonthSpread` to `OverviewSpendingOverTime` (`rangeTitle`, `months`
  and `isEmpty`). Each `OverviewSpendingMonth` holds `label` (the month initial), `semanticLabel` (the
  full month and year) and `value`, the total converted to a `double` only at this presentation boundary.
- `app/lib/ui/overview/overview_spending_over_time_section.dart` - `SpendingOverTimeTray` (the card, with
  the failed, skeleton and content states), `SpendingOverTimeContent` (the empty copy or the chart, and the
  'Open Trends' link) and `SpendingOverTimeChart`, a `MonthBarChart` built without `onSelect`, so its bars
  take no tap and no selection.
- `app/lib/ui/overview/overview_budget_watch_section.dart` - `BudgetWatchTray` (the card, with the
  failed, skeleton, empty and rows states), `BudgetWatchEmpty` and `BudgetWatchRows`, which renders the
  optional headline above the rows and each row with `BudgetCard` in the compact density
  (`BudgetCardDensity.compact`), passing the row's allowance note and forecast.
- `app/lib/ui/overview/overview_budget_watch_headline.dart` - the pure function `budgetWatchHeadline`,
  which turns `BudgetForecasts` into the headline text or null.
- `app/lib/ui/budgets/budget_list/budget_list_cards.dart` - `budgetListCards` and `BudgetListCard`,
  the row formatter shared by the Budgets list and Budget watch. Each card carries the allowance note
  (`budgetAllowanceNote`) and the optional forecast (`budgetRowForecast`, with its chip text, and `budgetTrackMarks`, with the fill, forecast line and limit line).
  The `BudgetForecastCopy` argument selects the chip wording: Budget watch passes
  `BudgetForecastCopy.budgetWatch`.
- `app/lib/ui/overview/overview_edit_draft.dart` - `OverviewEditDraft`, the pure value class behind
  Edit Overview, with no Flutter imports: `kinds`, `cardKinds`, `shown`, `hidden`, `canApply`,
  `move(from, to)`, `restoreDefault` and `applyTo`.
- `app/lib/ui/overview/overview_edit_sheet.dart` - `openEditOverview` (the presenter) and
  `EditOverviewSheet`, which holds the draft, builds the intro, the one reorderable list and the
  Restore default button, and applies the draft on Done. The private `_EditLayout` maps rendered
  list indices to `OverviewEditDraft.move` indices and `_EditList` builds the flattened rendered
  list.
- `app/lib/ui/overview/overview_edit_rows.dart` - `OverviewEditRow` (the 48 dp grip wrapped in
  `ReorderableDragStartListener`, the card title and the card subtitle), `OverviewEditHeading` (a
  section heading), `OverviewEditHiddenHint` (the empty-section hint row, used for both the Shown and
  the Hidden hint) and `OverviewEditSectionItem` with `OverviewEditSlot` (first, middle, last), which
  draws the tray surface and the joined border around each item of a section.
- `app/lib/ui/overview/overview_constants.dart` - the Edit Overview copy: `overviewEditShownLabel`,
  `overviewEditHiddenLabel`, `overviewEditShownHint`, `overviewEditHiddenHint`, `overviewEditIntro`,
  `overviewEditRestore` and `overviewEditDone`, and the Card statement copy: `overviewCardStatementTitle`,
  `overviewCardStatementSubtitle`, `overviewCardStatementEmpty`, `overviewCardStatementPayableLabel` and
  `overviewCardStatementCyclePrefix`.
- `app/lib/ui/overview/overview_this_month_section.dart` - `ThisMonthTray` (the card, with the failed,
  skeleton, empty and figures states), `ThisMonthFigures` (the Spent, Income and Net rows and the
  caption), `ThisMonthCaption` and `ThisMonthFigureRow`.
- `app/lib/ui/overview/overview_rows.dart` - `OverviewLoadError`, the failed-read message and filled
  Retry button shared by the Today and This month trays, a thin wrapper over `LoadErrorView.box`.
  The same file holds `OverviewRowFrame` (the bottom edge between rows), `OverviewAmountText` (a
  padded shared `AmountText`) and `OverviewEmptyCopy` (caption-role subtext copy).
  `OverviewHistoryNeeded` takes a `body` and renders the 'More daily history needed.' title line
  above `OverviewEmptyCopy(body)`; the Insights and Week so far trays share it.
  `OverviewLinkAction` is the shared link button (action colour, top padding) that the 'View History'
  link, both Budget watch links and the Account balances links use.
- `app/lib/ui/overview/overview_flow.dart` - `OverviewFlow` (`FlowBase`) subscribing to
  `OverviewStep` once, calling its required `onHistorySelected` callback for history requests, its
  required `onBudgetsSelected` callback for budget-list requests, its required `onTrendsSelected`
  callback for `OverviewTrendsRequested`, its required `onPlansSelected` callback for
  `OverviewPlansRequested`, its required `onAddPlanSelected` callback for `OverviewAddPlanRequested`,
  its required `onBudgetSelected`
  callback for a single-budget request, `openEditOverview` for Edit Overview requests,
  `openAccountPicker` for account picker requests, `openPocketPicker` for pocket picker requests and
  `openEditEntry` for entry requests.
  `BootChrome` supplies the budget, history, trends, plans and add-plan callbacks (`app/lib/ui/shell/boot_chrome.dart`). It supplies its page
  through `ShellPaneHost`. Its page builder
  passes the layout mode from `ShellPaneScope` and the page presentation to `OverviewScreen`.
- `packages/analysis/lib/summaries/today_summary.dart` - `TodaySummary` carries `spent`, `dailyGuide` and
  `monthlyCap`.
- `app/lib/ui/transactions/daily_list/transaction_row.dart` - `transactionRow` supplies titles,
  account lines, symbols and amount kinds for entries and projected plan occurrences.
- `app/test/ui/overview/` - view model tests, the `overview_screen_test.dart` button-to-step tests
  (320x760), `overview_grid_placement_test.dart`, `overview_slots_test.dart` (card kinds, the
  seeding rule and the nullable slot builder), `overview_content_test.dart` (the This month, Budget watch, Top categories, Card statement and Spending over time
  reads), `overview_top_categories_mapping_test.dart` (the pure Top categories mapping), `overview_spending_over_time_mapping_test.dart` (the pure Spending over time mapping), `overview_insights_mapping_test.dart` (the pure mapping),
  `overview_budget_watch_headline_test.dart` (the headline text),
  `overview_budget_watch_view_model_test.dart` (the Budget watch forecast rows, headline, gate and failure),
  `overview_insights_content_test.dart` (the Insights and Week so far reads),
  `overview_edit_draft_test.dart` (the draft), `overview_edit_sheet_test.dart` (the
  sheet's two widget cases), `overview_notices_test.dart` (the pure composers and copy) and
  `overview_notices_view_model_test.dart` (the save and plan notices, Dismiss and the dismissal lifetime)
  and the shared fixture.

## Edit Overview

The header's 'Edit Overview' action calls `OverviewViewModel.requestEditOverview`, which emits
`OverviewEditOverviewRequested`. `OverviewFlow` receives the step once and calls
`openEditOverview` (`overview_edit_sheet.dart`). That function calls `showAppSheet` with
`shellSheetPresentation`, so the sheet is a bottom sheet on phone and docked on open and desktop. It
is the only entry point. The view state and the notifier do not read the widget list. While the sheet
is up, the existing sheet occupancy shows Overview as one column behind the docked sheet, and Overview
does not preview the draft: the grid changes only after Done.

`EditOverviewSheet` holds an `OverviewEditDraft` seeded once from `overviewWidgetsOrDefault` applied
to the stored `overviewWidgets`, so the sheet always opens with at least one shown card. Every edit
changes only the draft. Done reads the live `displayPreferencesProvider` value, calls
`displayPreferencesProvider.notifier.replace(draft.applyTo(current))` and closes the sheet, so other
display preferences are never overwritten with a stale snapshot. Dragging the sheet down, tapping
outside it and system back close it without calling `replace`, and the draft is discarded with the
route. The header has no Cancel and no leading action. Done is a filled button that is disabled
while the draft has no shown card (`canApply`).

The draft rules:

- `shown` is the part of `kinds` that has a card, in stored order. `hidden` is every card kind not
  in `kinds`, in catalogue order (`overviewCardKinds`, enum declaration order). Hidden is not
  reorderable.
- `move(from, to)` takes indexes into the flattened sheet list: the shown rows, then the Hidden
  header at index `shown.length`, then the hidden rows. `to` is the final index after removal, as
  `ReorderableListView.onReorderItem` reports it. A move within the shown rows reorders them. A
  shown row dropped at or past the Hidden header becomes hidden. A hidden row dropped at or above
  the header becomes shown and lands at the drop position. Moving the header, hidden to hidden,
  an out-of-range index and a drop where the row started change nothing.
- Stored kinds without a card (possible only with an injected test catalogue, because every current kind
  has a card) keep their exact index when shown cards are reordered: a reorder
  writes the reordered shown subsequence back into the positions that card kinds hold. Hiding a
  card removes it from the stored list and showing a card inserts it, so a kind without a card that
  sits after that point shifts by one. Their relative order never changes.
- `canApply` is true while at least one kind is shown. A saved list without a card kind would
  render as the defaults, so Done is disabled instead of saving it. The last shown card may still be
  dragged into Hidden.
- Restore default sets `kinds` to `DisplayPreferences.defaults.overviewWidgets`, the fifteen-kind
  default, with no confirmation. It replaces the whole list, so stored kinds without a card are
  dropped.

The sheet body shows an intro, two visually distinct sections and a 'Restore default' button. Each
section has its own heading ('Shown on Overview' and 'Hidden') and its own tray surface, and a gap
separates the two. Each row shows a grip, the card title and the card subtitle. The Hidden section
lists every card kind that is not shown, in fixed catalogue order. Each section has an empty-state
hint row: 'Drag a widget here to show it.' in Shown when nothing is shown, and 'Drag a widget here to
hide it.' in Hidden when nothing is hidden. There is no Hide action, no '+ Add' action, no 'See all
widgets' link, no Add widgets view and no Added marker.

A card is hidden or shown only by dragging its grip between the sections, and it lands at the drop
position. The sheet is still one `ReorderableListView.builder` over one flattened rendered list:
the Shown heading, the shown rows or the Shown hint, a spacer, the Hidden heading, then the hidden
rows or the Hidden hint. It uses `buildDefaultDragHandles: false`, non-scrolling physics and
shrink-wrapping. Headings, hints and the spacer are plain items that carry no drag listener, so they
are not draggable. Each item sits in an `OverviewEditSectionItem`, whose slot decides which corners
are rounded, so the items of one section read as one tray. The private `_EditLayout` in
`overview_edit_sheet.dart` converts rendered indices to the draft indices described above. An item
that is not a row (a heading, a hint or the spacer) maps to nothing, so dragging it changes
nothing. A drop past the Hidden heading maps to the Hidden boundary, so the card becomes hidden. A
drop onto or around the Shown hint shows the card at position 0. The draft API (`shown`, `hidden`,
`canApply`, `move`, `restoreDefault`, `applyTo`) is unchanged by this mapping.

Only the 48 dp grip target of each row is wrapped in `ReorderableDragStartListener`. A drag on the
grip wins the gesture arena, so the sheet's drag-to-dismiss does not start, while a drag anywhere
else on the row still reaches the sheet's dismiss physics. The drag proxy is a `Material` with the
sheet fill (`context.colors.raised`) and a small elevation and radius. There are no Move up or Move
down buttons.

## Module interactions

### Section providers and readiness

`OverviewNotifier` is an `autoDispose` provider scoped to the mounted Overview view. Its `build` is
synchronous, so the screen has no whole-screen loading state; only the per-section skeletons below
appear. A failed build ends in `AsyncError` and shows an error state, never a spinner.

Each section provider watches only its own reads and the Ledger revision
(`analysisQueriesProvider.select`), so a change to another read neither runs this section's mapping nor
rebuilds its widget. A section derived from the ledger alone rebuilds on a ledger change and not when a
read settles. The readiness rule is one shared definition (`readinessOf`, `sectionStateOf` for one read and
`unreadySectionOf` for several, in `section_state.dart`): a section is failed when any of its reads failed,
loading unless every read is ready and current at the Ledger revision, and ready otherwise. Each
section is judged on its own, so one frame can show sections at different revisions: a section whose
reads lag shows its skeleton while the others show content. This is the decided behavior; nothing
asserts a common revision.

To add a section, write its mapping, its provider in `overview_section_providers.dart`, its tray
widget and its `OverviewCard` entry. No central build method changes. Trays take a `SectionState`;
Recent entries, Coming up, Safe to spend and Subscriptions show `OverviewLoadError` with Retry if
their read ever fails, although their reads are ledger-only and evaluate synchronously.

The notes below describe each section's reads.
It calls `readToday()`, `readRecent()` and `readUpcoming()` and maps the results. It also calls
`readPeriod(window: monthWindow(today))` and `readRegisterDays(window:)` for that same month, and
`AnalysisQueries.readBudgets(month:)` and `AnalysisQueries.readBudgetForecasts()` for the month of
today. It never reads
`budgetsMonthProvider`, so changing the month on the Budgets screen does not change Budget watch.
`readToday()` is a mixed read, so the view state carries `today` only while the read is current for
the Ledger revision and otherwise null, which renders the Today skeleton instead of a stale summary; `readRecent()`
and `readUpcoming()` depend on the Ledger only and are available at once. A null section value
renders a skeleton for that section alone. A failed `readToday()` renders 'Couldn't load today's
spending' and a filled Retry in the Today tray. A failed `readPeriod()` renders 'Couldn't load this
month's totals' and a filled Retry in the This month tray. A failed `readBudgets()` or a failed
`readBudgetForecasts()` renders 'Couldn't load your budgets' and a filled Retry in the Budget watch
tray. All three Retry buttons call
`OverviewViewModel.retryReads`, which calls `AnalysisQueries.retry()` to clear the failed evaluations and
request a cache refresh.
Recent entries and Coming up keep rendering. `recordedToday` is
read only beside a current Today summary, so the empty headline never appears over stale data.
`thisMonth` is carried only while the `readPeriod()` result for the current month is current for the
Ledger revision, the same gate as `today`; otherwise the This month tray shows a skeleton. The month
comes from `todayProvider`, so a day rollover into a new month reads the new month at once.
`budgetWatch` follows the same gate, with two reads: it is null, which renders a skeleton, until the
`readBudgets()` result and the `readBudgetForecasts()` result are both current for the Ledger revision.
`budgetWatchHeadline` is computed only when the rows are ready.
Its section provider also calls `AnalysisQueries.readMatchedDayInsights()` and
`AnalysisQueries.readWeekSoFar()`, both parameterless mixed reads at today. `insights` and
`weekSoFar` follow the same current-revision gate as `today`: each is null, which renders a skeleton,
until its read is current for the Ledger revision. A failed `readMatchedDayInsights()` renders
'Couldn't load your insights' and a filled Retry in the Insights tray, and a failed `readWeekSoFar()`
renders 'Couldn't load this week's spending' and a filled Retry in the Week so far tray; both flags
(a `SectionFailed` `insights`, a `SectionFailed` `weekSoFar`) clear through the same `OverviewViewModel.retryReads`. The one
exception to the gate is `insightsSettledEmpty`, described under Gotchas and invariants. `readPayableCards()` is a ledger-only read, so it is ready at once and has no failed state and no Retry. Its memo key holds today and the Ledger revision, so a day rollover recomputes the days to the cut. `overviewCardStatementsProvider` maps its value, and a loading section renders the Card statement skeleton, as Recent entries and Coming up do. Each row's figures equal `readCardStatement(accountID:)` for that card.
`accountBalances` has no `AnalysisQueries` read. `overviewAccountBalancesProvider` builds its rows
synchronously from `ledger.state` and the chosen IDs through the mapping in
`overview_account_balances_mapping.dart`, as it does for Recent entries, so the section is ready at once
with no skeleton, no failed state and no Retry. The provider also watches
`chosenAccountIDsProvider` (`boot/overview_preferences.dart`), which selects
`accountBalanceIDs` from `displayPreferencesProvider`. The projection has value equality, so the provider rebuilds when the chosen set changes,
on every ledger change and on a day change, and does not rebuild when `replace` changes any other
display preference, such as `overviewWidgets`, while the chosen IDs stay equal.
Its section provider also calls `AnalysisQueries.readCategoryBreakdown` with `period` the month
start of today, `mode` `AnalysisPeriodMode.month`, `kind` `CategoryKind.expense` and `level`
`BreakdownLevel.categories`. `topCategories` follows the same current-revision gate as `today`: it is
null, which renders a skeleton, until the read is current for the Ledger revision. A failed read sets
a `SectionFailed` `topCategories`, and the tray renders 'Couldn't load your top categories' and a filled Retry
that calls `OverviewViewModel.retryReads`, the same path as the other Retry buttons. The month comes
from `todayProvider`, so the card never follows the month chosen on another screen.
Its section provider also calls `AnalysisQueries.readMonthSpread` with `endMonth` the month start of
today and `kind` `CategoryKind.expense`. The read always holds twelve months ending in that month
(`packages/analysis/lib/summaries/month_spread.dart`). `spendingOverTime` follows the same
current-revision gate as `today`: it is null, which renders a skeleton, until the read is current for the
Ledger revision. A failed read sets a `SectionFailed` `spendingOverTime`, and the tray renders 'Couldn't load your
monthly totals' and a filled Retry that calls `OverviewViewModel.retryReads`. The 'Open Trends' link calls
`OverviewViewModel.requestTrends`, the same path as the Top categories link.
The 'Open Trends' link calls `OverviewViewModel.requestTrends`, which emits `OverviewTrendsRequested`.
`OverviewFlow` receives it once and calls `onTrendsSelected`, and `BootChrome` wires that to
`shellNavigationProvider.notifier.openHistoryTrends()` (`app/lib/ui/shell/shell_navigation.dart`).
Overview does not know about History or Trends.
Tapping 'View History' calls `OverviewViewModel.requestHistory`; `OverviewFlow` receives the
resulting `OverviewHistoryRequested` exactly once. On every layout `BootChrome` supplies a callback that selects the
`ShellDestination.history` slot (`app/lib/ui/shell/boot_chrome.dart`); the flow pushes no route and
History mounts fresh at the current month with an empty stack, and nothing is carried over from Overview before it mounts.
History has no back-to-Overview control.
The 'Set a monthly cap' link in the Today tray calls `OverviewViewModel.requestBudgets`, which emits
`OverviewBudgetsRequested`. `OverviewFlow` receives it once and calls `onBudgetsSelected`.
`BootChrome` wires that callback to `moneySegmentProvider.notifier.openAt(MoneySegment.budgets)`.
`openAt` sets the segment to Budgets and selects the Money destination. The segment is kept while Money
is unmounted, so Money mounts at Budgets with no budget preselected, whichever segment it showed last. Overview does not know about
Money. The link is absent while an unscoped budget exists. While an AppSheet covers the shell, a tap on
the link reaches the modal barrier and only dismisses the sheet. On open and desktop the docked sheet
leaves the link visible, so the first tap dismisses the sheet and a second tap navigates.
The Budget watch links 'Add a budget' (empty tray) and 'View budgets' (tray with rows) both call
`requestBudgets` and so share this path: Money opens at Budgets with nothing selected. A Budget watch
row tap calls `OverviewViewModel.openBudget`, which emits `OverviewBudgetRequested` only for a budget
that exists in the ledger. `OverviewFlow` calls `onBudgetSelected`, and `BootChrome` passes the ID to
`requestBudgetSelection` (`app/lib/ui/budgets/budget_list/budget_selection.dart`). That function sets
the kept-alive `pendingBudgetSelectionProvider` and then calls
`moneySegmentProvider.notifier.openAt(MoneySegment.budgets)`. `BudgetsFlow` listens to the pending
provider and, after the frame, clears it and sets `selectedBudgetProvider`, so the budget opens as a
phone detail page or an open and desktop pane. The pending provider exists because
`selectedBudgetProvider` is autoDispose and cannot hold a value before Money mounts, and because
providers cannot be written during build. Overview does not know about Money or Budgets selection.
Recent entries rows are tappable: `OverviewViewModel.openEntry` emits `OverviewEntryRequested` only
for entries active in the ledger, and `OverviewFlow` calls `openEditEntry`
(`app/lib/ui/transactions/entry/edit_entry_presenter.dart`). The Edit entry sheet presents over the
Overview tab and does not change the shell selection.

The save notice and the plan notice read the save state (`saveStateProvider`, written by the app boot,
see `ledger-runtime.md`), the ready Ledger and `todayProvider`. They do not read any other view model.
The plan notice's Review button calls `OverviewViewModel.runNoticeAction(reviewPlans)`, which emits
`OverviewPlansRequested`. `OverviewFlow` receives that step once and calls `onPlansSelected`.
`BootChrome` wires the callback to `moneySegmentProvider.notifier.openAt(MoneySegment.plans)`
(`app/lib/ui/shell/boot_chrome.dart`), which selects the Money destination on the Plans segment. Overview
does not know about Money or Plans. The Dismiss button calls `runNoticeAction(dismissPlans)`, which emits
no step. It writes the keys of every plan that `blockedPlans` reports at that moment into
`planNoticeDismissalsProvider`, and the notice disappears. The Plans list (Money > Plans) keeps its own
notices and is not affected by that dismissal.

Three newer cards have their own providers. Safe to spend is built by `overviewSafeToSpendProvider`: it asks the domain `spendableAccountIDs(ledger)` (exported from `domain.dart`)
for the automatic spendable set and, once the parameterless, ledger-only
`AnalysisQueries.readSafeToSpend()` is ready, maps to `OverviewSafeToSpendNoAccount` when the set is
empty; the set is not computed while the read is loading or failed, so those states render the skeleton or Retry as for any section. The card reads no display preference, so no
preference change rebuilds it. Pace vs usual calls `readMonthPace()` and follows the current-revision gate
of `today`: `SectionLoading` renders a skeleton, and a failed read sets a `SectionFailed` `paceVsUsual` with a Retry that
calls `retryReads`. Subscriptions calls the ledger-only `readSubscriptions()`, which has no failed
state; a null `subscriptions` renders a skeleton.
'View Coming up' (Safe to spend) calls `requestPlans`, which emits `OverviewPlansRequested`, the same
path as the plan notice's Review: `OverviewFlow.onPlansSelected` opens Money on Plans. 'Add a plan'
(Subscriptions) calls `requestAddPlan`, which emits `OverviewAddPlanRequested`.
`OverviewFlow.onAddPlanSelected` (required) is wired by `BootChrome` to
`newPlanEntryRequestProvider.notifier.openNewPlanEntry()` (`shell_navigation.dart`). `AppShell`
picks the request up in a post-frame callback (at `initState` and on every change), consumes it
before opening, then calls `openNewEntry(pickRecurrence: true)`. The presenter's `_AddSession`
calls `requestPickRecurrence` once after the prefill, so the Repeat picker opens with no frequency
preset. A request made while Add entry is already open is dropped, because `open` returns early on
an existing session (`new_entry_presenter.dart`).

## Read definitions

- Today: expense items dated today. The daily guide and `monthlyCap` come from the unscoped
  budget's limit. Without an unscoped budget both are null and the tray
  shows 'Set a monthly cap to see a daily guide.' with a 'Set a monthly cap' link.
- Today shows 'Nothing recorded today' instead of an amount when no active entry is dated today
  (`overviewRecordedTodayProvider`), so an unknown day is never drawn as zero spending.
- This month: committed spent, income and net over `[monthStart, nextMonthStart)` for the month of
  today, from `readPeriod`. Entries dated after today count. A transfer counts only when its treatment
  makes it an expense or income item, as in `readPeriod`. Spent is the period's expense total negated.
  Each figure is a value-signed string without a currency symbol (`formatSignedMoney`). The net colour
  comes from `netKind` through `AmountStyle`: income when positive, expense when negative, and the text
  colour when zero. The caption is the month name only. The month is empty when `readRegisterDays` for
  it holds no active entry of any kind, so an empty month is judged by entries and not by zero totals;
  an empty month shows 'No entries this month' with the month name below it. When the register read has
  no value, the figures show. The month name sits under the figures, and the bottom divider of the Net
  row separates them.
- Budget watch: the top 3 category budgets of the month of today from `readBudgets`, highest
  utilization first, formatted by `budgetListCards` (the function the Budgets list uses) and rendered
  with `BudgetCard` in the compact density. The unscoped All spending budget never gets a row. The tray
  is empty, with 'No budgets yet.' and an 'Add a budget' link, when no category budget exists, including
  when only an All spending budget exists. With rows it ends in a 'View budgets' link.
  Each row carries an allowance note: '<amount> a day to stay within budget', or 'Over budget' in the
  expense colour. The note needs no baseline. When `readBudgetForecasts` holds a forecast for the
  budget, the row also shows a chip, 'On pace' or 'Over by <amount>' (the Budgets list adds 'at this
  pace', Budget watch does not), and a forecast line on the track. When spend or the forecast passes the limit, the track rescales
  to the larger of the two (`budgetTrackMarks`), the forecast line sits at the projection on that
  scale in the expense colour when over, and a neutral limit line, taller than the track, marks the
  limit. Spend exactly at the limit draws no limit line. A row over its limit without a forecast still
  gets the rescaled fill and the limit line. Without a baseline, which means fewer than 3 complete months
  of history, the forecasts hold no entries, so rows keep the allowance and have no chip or line.
  The headline above the rows reads 'N budgets on course to go over this month.', '1 budget on course
  to go over this month.' or 'No budgets on course to go over this month.' for zero. `N` is the
  forecasts' over count, which includes the All spending budget and the derived cap. The headline shows
  only with a baseline and is null otherwise. Budget watch never shows the forecast legend, which
  belongs to the All spending section of the Budgets list.
- Top categories: the first three rows of `readCategoryBreakdown` for the month of today, in the
  read's own order, mapped by `overviewTopCategories`. The bucket rules are the ones History's Top
  categories uses, so the Uncategorized bucket and the synthetic transfer-expense buckets
  ('Savings transfers') can appear. The read keeps only buckets whose expense total is above zero
  (`category_breakdown.dart`), so a month whose expenses net to zero or less in every bucket has no
  rows. The amount is the bucket total negated and formatted without a currency symbol
  (`formatSignedMoney`). `barRatio` is the row amount divided by the top row amount, so the top row
  is full width and the others are relative to it. The caption is '<Month> so far'. With no rows the
  card shows 'No spending yet' under the caption and keeps the 'Open Trends' link. Fewer than three
  rows render without padding.
- Spending over time: twelve monthly expense totals from `readMonthSpread`, oldest first, ending with the
  month of today, mapped by `overviewSpendingOverTime`. The title is the range of the first and last
  month ('Nov 2025 - Oct 2026'), and it reads 'Spending over time' while the read is loading or failed.
  Each month is one bar, labelled with its month initial and read aloud with its full month and year.
  Every bar is a value bar: the gap, blank and incomplete statuses of `MonthBarSlot` are not used, and the
  card has no qualifier line. The card is empty when all twelve totals are zero. It then shows 'Your
  monthly totals appear here once you record spending.' in place of the chart and keeps the 'Open Trends'
  link. Income never counts, because the read is for the expense kind. The bars take no tap and make no
  selection.
- Insights: up to 2 lines from `readMatchedDayInsights`, mapped by `overviewInsights`
  (`overview_insights_mapping.dart`) in the read's own ranked order; the read's
  `InsightRules.maximumCategoryChanges` is the only cap. A line reads '<Category> is S$X higher than
  your usual start.' or '<Category> is S$X lower than your usual start.', with 'are' in place of 'is'
  for synthetic transfer buckets. The category name is the ledger category name, falling back to
  `analysisBucketName` for Uncategorized and synthetic buckets. The amount is the absolute difference
  and its span takes the expense tone when higher and the income tone when lower. When the state is
  history-needed the tray shows 'More daily history needed.' with the body 'Keep adding entries to
  compare the same days in earlier months.'. An available result with no rows renders nothing.
- Week so far: from `readWeekSoFar`, mapped by `overviewWeekSoFar`. The range reads
  '<week range> / <n> days', or '<day month> / 1 day' on a Monday, so it shows the elapsed days. Below
  it are the observed total, formatted like Today's spent figure, and the usual note 'Usual is
  <mean>, the average of <t1>, <t2> and <t3> over the same days of the last three weeks.' with the
  three totals oldest first. The sentence '<amount> more than usual' or '<amount> less than usual'
  shows only when the change qualifies (`WeekSoFar.qualifies`); it has no tone. The total takes the expense tone when the week is above usual and the income tone
  when it is below usual, but only while that sentence is shown; otherwise the total is neutral
  (`OverviewWeekAvailable.totalTone` is null for neutral). There is no bar
  chart. When the state is history-needed the tray shows 'More daily history needed.' with the body
  'Record more entries over the last three weeks to compare this week fairly.'.
- Card statement: every active card account with a statement day and a Payable above zero, from
  `readPayableCards`, in nearest-cut order. Ties go to the card name and then to the ID. The list has
  no cap. A row has a header with the card name and the days to the cut, a 'Payable' label with its
  amount, and a caption 'Closes <d MMMM> / This cycle <amount>'. The days read '<n> days' for two or
  more and '1 day' for tomorrow. A cut is never today, because the cut day starts the next cycle.
  Payable is the owed total of entries dated before the cut. This cycle is the card's non-transfer expenses
  from the start of the cycle through today. When no card qualifies, the tray shows one line, 'No card
  statements to pay.' The card has no tap target, no picker and no stored choice.
- Recent entries: at most 4 active entries dated before tomorrow, newest first; same-day entries
  order by id descending. A row caption is
  '<Today or d MMM> / <category> / <account line>' and the title is the entry name, falling back to
  the category title.
- Coming up: the next 42 days from `readUpcoming()`, in its date order. A statement row reads
  '<card> statement closes' with 'This cycle so far: <amount>' and a card icon in place of an
  amount. Plan occurrences read 'Plan / <account line>' and dated-ahead entries read
  'Dated ahead / <account line>'.
- Account balances: the accounts and pockets the owner chose, from `LedgerState` through
  `overview_account_balances_mapping.dart`, with no `AnalysisQueries` read. The chosen IDs are
  `DisplayPreferences.accountBalanceIDs`, stored on the device only (`settings-ui.md`). The mapping
  walks the active accounts in Money list order, the order of `accountsInMoneyListOrder` that the
  Accounts sections share (`accounts-ui.md`), whatever order the IDs were chosen in. A chosen account
  gets a row named after the account, with the signed `Accounting.accountTotal` formatted without a
  currency symbol, so a card in debt shows a minus sign, for example `-1,234.00`. This differs from the
  Accounts screen, which shows a card's clamped payable. An account with active pockets also carries a
  breakdown: an 'Own balance' line with `Accounting.balance` of the account, one line for each active
  pocket with its own balance in pocket order, and the note 'Own balance and <n> <pocket|pockets>,
  counted once'. The count is written as a word from one to nine ('one pocket', 'two pockets') and in
  digits from 10. An account without active pockets shows only its name and total. A chosen pocket gets
  its own row after its parent's row, named by `LedgerState.sourceName` ('Parent/Pocket') with its own
  `Accounting.balance` and no breakdown, even when the parent is also chosen. The parent's total still
  includes its active pockets. Pockets are reached only through active accounts, so a binned account, a
  binned pocket, a pocket whose parent is binned, a purged ID and an unknown ID are all dropped, and a
  binned pocket is also absent from its parent's breakdown. Rows have no tap target.
  With no rows, whether nothing is chosen or every chosen item is dropped, the card shows 'Choose the
  accounts to show here.' and a 'Choose an account' link. With rows, the card ends in a 'Change
  accounts' link. Both links call `OverviewViewModel.requestAccountPicker`.
- The Account balances card has the title 'Account balances', and its Edit Overview subtitle reads
  'Balances of the accounts you choose'.
- Choose accounts picker: `requestAccountPicker` builds the choices with `overviewAccountChoices` and
  emits `OverviewAccountPickerRequested` with the choices and the stored chosen set. `OverviewFlow`
  receives the step once and calls `openAccountPicker`, a `showAppSheet` presentation like
  Edit Overview, with the title 'Choose accounts' and a header Done button. The body is a checkbox
  list of every active account of the types the Accounts screen lists (`accountsInMoneyListOrder`), in the same order, with its name and signed total, and each active
  account's active pockets as indented rows with their balances. Loan and overdraft accounts are not listed anywhere today, the same pre-existing gap as the
  Accounts screen. Binned accounts and pockets are not offered. Cards are offered like any other account. With no active account the list is empty and has
  no extra copy. The sheet holds a draft that starts from the stored set. Done returns the whole draft,
  and the flow passes a non-null result to `OverviewViewModel.setChosenAccounts`, which reads the live
  preferences and calls `replace(current.copyWith(accountBalanceIDs: ...))`, so other preferences are
  never overwritten with a stale snapshot. Dragging the sheet down and tapping outside it dismiss it
  and save nothing, and it has no Cancel button. Because Done writes the whole draft, a stored ID for a
  binned account survives the save, and the account returns to the card if it is restored.

- Safe to spend: the parameterless `AnalysisQueries.readSafeToSpend()` (identity 'safe-to-spend'). The
  owner chooses nothing. The domain derives the spendable set through `spendableAccountIDs(ledger)`:
  the active cash, checking, savings and prepaid accounts, with pockets never counted. The domain
  computation is in `recurring-plans-and-accounting.md`. The stored key `display.v1.safeToSpendAccounts`
  is retired (`settings-ui.md` describes the storage). When no account is eligible the card shows the
  sparse line 'Add a checking or savings account to see Safe to spend.' (`OverviewSafeToSpendNoAccount`,
  rendered by `OverviewSafeToSpendNoAccountContent`) with no link. Otherwise the figures state shows the
  spendable balance, cards owed, planned outflows, the amount and a note, with a 'View Coming up' link
  as its only link. The card has no picker, no 'Choose accounts' link and no 'Change accounts' link.
- Pace vs usual: `readMonthPace` mapped by `overviewPaceVsUsual`. With no usual pace the card is
  sparse (`OverviewPaceHistoryNeeded`). Otherwise it shows the gap to the usual pace with its direction
  (ahead or behind), a summary line, a legend and an `fl_chart` line chart of cumulative spend against
  the usual line. A failed read shows a failed state with Retry. Like every other card, it spans
  one column.
- Subscriptions: ledger-only `readSubscriptions` mapped by `overviewSubscriptions`. With no plans it
  shows the sparse empty line and an 'Add a plan' link. Otherwise it shows the monthly total, the plan
  count and one row per next charge in `OverviewUpcomingRow` form, skipping a charge whose plan is
  missing from the ledger.
- Savings pocket: the one pocket the owner chose, from `LedgerState` through
  `overview_savings_pocket_mapping.dart`, with no `AnalysisQueries` read. The chosen ID is
  `DisplayPreferences.savingsPocketID`, stored on the device only under `display.v1.savingsPocket`
  (`settings-ui.md`). `overviewSavingsPocket` walks `accountsInMoneyListOrder` and `activePockets` and
  returns the pocket whose ID matches. It carries `pocket.name` only, never `sourceName`, so the card shows
  'Holiday' and not 'Parent/Holiday', and the balance is `Accounting.balance` of the pocket, formatted
  without a currency symbol, the same figure as the pocket lines of Account balances. A null ID, an
  unknown ID, a purged ID, a binned pocket and a pocket whose parent is binned all give null.
  The card has the title 'Savings pocket', and its Edit Overview subtitle reads 'The balance of a pocket
  you choose'. In the Choose state, the seed state and the state for a missing or binned pocket, it shows
  only a 'Choose a pocket' link. In the chosen state it shows the pocket name, its balance, the hint 'Set
  a target to see your progress.' and a 'Change pocket' link. There is no target button, editor or
  storage. Both links call `OverviewViewModel.requestPocketPicker`.
- Pocket picker: `requestPocketPicker` builds the groups with `overviewPocketGroups` and emits
  `OverviewPocketPickerRequested` with them. `OverviewFlow` receives the step once and calls
  `openPocketPicker`, a `showAppSheet` presentation like the account picker, with the title 'Choose a
  pocket'. The header has no leading or trailing action: no Cancel, Done or clear. The body groups the
  active pockets under their active parent account, one section per account with at least one active
  pocket, in Money list order and with the pockets sorted by name. Same-named pockets under two parents
  land in separate groups. Binned pockets and pockets of binned accounts are not offered, and loan and
  overdraft accounts are not listed, the same gap as Account balances. With no active pocket the body is
  empty with no extra copy. Tapping a row closes the sheet with the pocket ID, and the flow passes a
  non-null result to `OverviewViewModel.setSavingsPocket`, which reads the live preferences and calls
  `replace(current.copyWith(savingsPocketID: ...))`, so other preferences are never overwritten with a
  stale snapshot. Dragging the sheet down and tapping outside it dismiss it and store nothing. A stored
  ID for a binned pocket survives, because only `setSavingsPocket` writes the ID, and the card returns
  when the pocket is restored.

## Gotchas and invariants

- Slot keys are `ValueKey(kind)`, so a reorder keeps slot state. Kinds must be unique: the grid collects
  slots into a map by kind, so a duplicate would render once without an error. The preferences store
  de-duplicates and drops unknown codes.
- All layouts render the slots through one `OverviewWaterfall`, so every slot stays a keyed sibling
  of the same parent. A reorder, a window resize across 1250 dp and opening or closing a sheet all
  keep each slot's state. Per-column widgets would remount a card that changes column, and
  `IntrinsicHeight` would forbid a `LayoutBuilder` inside a future card, so the render box measures
  each card itself and has no intrinsic sizes.
- Placement depends on rendered heights, so a card whose height changes (a skeleton becoming
  content) moves every later card. Tests prove the pure rule and the column count wiring, never the
  geometry.
- Placement never reorders cards, so the bottom edges of the columns stay ragged. Each card goes at the
  top of the shortest column, so a column can end lower than its neighbours.
- Placement runs only over slots whose builder returns a widget. Every current kind has a card, and a
  future kind without one would never take a cell.
- An empty Insights card takes no slot. `OverviewSlotBuilder` is nullable, and the `insights` builder
  returns null while `insightsSettledEmpty` is true. `OverviewSlotGrid` leaves a null slot out of the
  slot map, so no cell and no 10 dp gap is added; a `SizedBox.shrink()` would still leave the gap.
  The kind stays a card kind and stays Shown in Edit Overview.
- Old saved lists do not get the new cards. A stored `overviewWidgets` list without `insights` or
  `weekSoFar` hides them until the user adds them in Edit Overview; only the defaults carry them. The
  same holds for `safeToSpend`, `paceVsUsual` and `subscriptions`.
- The Safe to spend set is derived from the ledger, not chosen, so it is independent of the Account
  balances set. Binning the only eligible account switches the card to the sparse no-account line, and
  restoring it brings the figures back.
- `insightsSettledEmpty` is the one exception to the current-revision gate. `overviewInsightsSettledEmptyProvider`
  computes it from the raw `readMatchedDayInsights()` value, current or stale: it is true when that
  value is available with no changes, and `_readMixed` keeps the previous value while a refresh is
  pending, so the empty card stays absent through a refresh instead of flashing a skeleton. It
  applies to Insights only; Week so far and every other card keep the plain gate. It clears when
  rows arrive, when a history-needed result arrives, when the read fails (so a failure always shows
  the retry) and when no settled result exists yet. `insights` itself stays null while pending.
- An Overview whose only Shown card is an empty Insights card renders blank.
  `overviewWidgetsOrDefault` judges card kinds, so it does not fall back to the defaults.
- Any AppSheet that covers the shell collapses Overview to one column on open and desktop, not only
  Add entry and Edit entry.
- On open, a window about 780 dp wide or narrower (680 dp of grid for three columns, plus 28 dp of
  page padding and the 72 dp rail gutter) renders one column, because three columns would be narrower
  than 220 dp.
- `OverviewNotifier` and the section providers do not depend on the widget list; each provider stays
  synchronous and ledger-derived.
- The 'Set a monthly cap' link is a `MonthlyCapAction` button with a 48x48 minimum tap target. Its
  tap opens Money at Budgets. Under a covering sheet it only dismisses that sheet, as described under
  Module interactions.
- Top categories rows are not tappable. Only the 'Open Trends' link acts, and it opens Trends from the
  History destination without carrying a category.
- A stored `overviewWidgets` list never gains `topCategories`. `DisplayPreferences.defaults` does not
  include `topCategories`, so only Edit Overview adds the card to a saved list.
- A stored `overviewWidgets` list never gains `spendingOverTime`. Only the defaults carry it, so a saved
  list shows the card after the user adds it in Edit Overview.
- The Card statement card is untappable. It has no tap target, sends no request and emits no step.
- On a statement day Coming up shows the card's statement closing today, while Card statement shows the
  cut in the next month. Coming up shifts back one day on the cut day and Card statement does not, so
  the two sections disagree on that day.
- Card statement Payable counts only entries dated before the cut. An entry dated on or after the cut
  makes it differ from the card's full account total. A card
  that owes only through such an entry is not listed.
- A stored `overviewWidgets` list never gains `cardStatement`. Only the defaults carry it, so a saved
  list shows the card after the user adds it in Edit Overview.
- 'View History' is a real action; it stays reachable for empty and section-loading Recent
  entries, not only for nonempty rows.
- The This month card is deliberately untappable. It sends no History request and emits no step, so a
  tap does nothing.
- The This month card is in the default list. A stored `overviewWidgets` list without `thisMonth` hides it.
  The same holds for Budget watch: an install that saved a display setting before it joined the default
  list never shows it until the user adds it in Edit Overview.
- A stored `overviewWidgets` list never gains `accountBalances`. Only the defaults carry it, right after
  `comingUp`, so a saved list shows the card after the user adds it in Edit Overview. The fifteen-kind
  default list also drives Restore default.
- A stored `overviewWidgets` list never gains `savingsPocket` either. Only the defaults carry it, right
  after `spendingOverTime`, so a saved list shows the card after the user adds it in Edit Overview, where
  it appears in Hidden between Spending over time and Budget watch in catalogue order.
- The Savings pocket card drops a binned, purged or unknown pocket, and a pocket of a binned parent, at
  render time only and shows the Choose state. The stored ID is kept, so restoring the pocket from the
  Recycle Bin brings the card back. Nothing clears the ID, because there is no clear option.
- The Savings pocket card is built from the ledger by `overviewSavingsPocketProvider` and never by a widget.
  The provider watches a `select` projection of `savingsPocketID`, so other preference
  changes do not rebuild it.
- The Account balances card drops binned and unknown items at render time only. The stored chosen IDs
  keep every ID, including one for a binned account, so restoring that account from the Recycle Bin
  brings its row back. Saving an empty chosen set removes the stored key.
- Account balances rows are built from the ledger by `overviewAccountBalancesProvider` and never by a widget, and
  the provider does not read the accounts view model, which is scoped to the Accounts view.
- Budget watch reads the month of today, so a month chosen on the Budgets screen does not affect it.
  Its figures match the Budgets list only while the list shows the current month.
- Very large figures (7-8 digits) can overflow at the narrowest 220 dp column with 2x text. Recent
  entries rows can overflow the same way.
- The header has the 'Edit Overview' action. The gear of the reference frame is still not rendered.
- The save notice and the plan notice appear only on Overview. No other destination shows the save
  state. The Plans list in Money keeps its own per-plan notices (`accounts-ui.md`, Plans segment), so a
  blocked plan can show in both places.
- Plan dismissals (`planNoticeDismissalsProvider`) are held in memory and last until the app restarts. A dismissal is keyed by plan ID
  and first missed date, so a plan that blocks on a later missed date shows its notice again. A
  dismissal never resolves the block, and a plan that stops being blocked drops out of the notice
  on its own.
- A plan dismissed earlier stays out of the notice while it remains blocked on the same missed date.
  If a second plan becomes blocked, the notice names only that second plan. The title and the count use
  only the plans that are not dismissed.
- The save notice uses one copy for both `retrying` and `failedWillRetry`. It has no action and no
  dismissal.
- The fresh-install framing of the reference ('Start with an account' tray, 'Add your first entry'
  link) is not rendered.
- `OverviewFlow` is mounted by `AppShell` as the default `overview` destination on both
  layouts (`app/lib/ui/shell/app_shell.dart`, `app/lib/ui/shell/boot_chrome.dart`); tests may still
  mount it directly.
- `OverviewFlow` uses `ShellPaneHost` when a `ShellPaneScope` is present. Direct Overview fixtures
  keep the standalone screen behavior.
- Every visual value in `overview_screen.dart` is a named constant. Coming up rows pass the date
  column to `MedallionRow.leading`, which replaces the medallion. That column is the shared `DateBadge`
  (`app/lib/ui/common/lists/date_badge.dart`), built in `UpcomingRowContent`
  (`app/lib/ui/overview/overview_coming_up_section.dart`). Plans rows use the same badge.

- The Edit Overview index mapping lives in the private `_EditLayout`, so it has no unit test. Only
  the draft's own `move` is unit tested. Hint rows are real drop targets, but in practice a drag
  must travel past the edge of the neighbouring section before the list reports a drop on a hint, so
  a short drag from the last row of one section toward the other can leave the card where it was.
- `OverviewEditHiddenHint` serves both sections, so its name describes only the Hidden use.
- `app/lib/ui/overview/overview_preference_types.dart` lets `overview_slots.dart` read the preference types without importing `settings/`.
- `app/lib/ui/overview/overview_edit_rows.dart`: the outline is drawn on a rect that overshoots the open edges and is clipped to the item, so stacked items join into one continuous border.
- `app/lib/ui/overview/overview_edit_draft.dart`: reorder indexes address the flattened sheet list (shown rows, the Hidden header at index `shown.length`, then hidden rows). `to` is the final index after removal, as `ReorderableListView.onReorderItem` reports it.
- `app/lib/ui/overview/overview_section_providers.dart`: a section provider watches only its own read, so a change to another read neither reruns its mapping nor rebuilds its widget. A section that combines two reads calls it twice. Sections derived from the ledger alone have no read, so they are always ready and rebuild on a ledger revision change. The insights-empty flag reads the value even when stale so the tray does not flash back to a skeleton.

## Requirements

- Section order is the stored `overviewWidgets` order. A stored list with no card kind (with the current catalogue, only an empty list)
  renders as `DisplayPreferences.defaults.overviewWidgets`
  through `overviewWidgetsOrDefault`. With the current catalogue every kind has a card, so only an
  empty list triggers the fallback. That fallback judges card kinds, not rendered output, so a
  stored list with a card kind is never replaced even if its cards render nothing. A list with at
  least one card kind is returned unchanged
  (`app/test/ui/overview/overview_slots_test.dart`). The grid's use of the function has no widget
  test.
- `overviewCardKinds` lists the sixteen kinds with a card in declaration order, and the defaults are
  the fifteen-kind list without `topCategories` (`app/test/ui/overview/overview_slots_test.dart`). `topCategories` has a titled
  card listed right after `recentEntries` (same file). `spendingOverTime` has a titled card and builds a
  widget while pending, after a failure, when empty and with months (same file, group 'overviewCardFor
  spendingOverTime'), and it sits at index 8 of the defaults, followed by `savingsPocket` at index 9 and `weekSoFar` at index 10 (same file). `savingsPocket` has a titled card that builds a widget for the Choose state and the chosen state, and comes right after `spendingOverTime` in `overviewCardKinds` (same file). `overviewSlotFor` returns
  null for `insights` while `insightsSettledEmpty` is true and a widget for a history-needed or
  failed Insights state (same file, with a hand-written fake `OverviewViewModel`).
- Insights lines, amount kinds, the 2-row cap, the 'Uncategorized is' and 'Savings transfers are'
  wording, the Week so far range, comparison and usual note, and the Monday '1 day' range are
  covered by `app/test/ui/overview/overview_insights_mapping_test.dart` and
  `app/test/ui/overview/overview_insights_content_test.dart`. The content test also covers the
  history-needed states with the seed ledger and the `insightsSettledEmpty` cases: an available
  result with no rows, a refresh after an empty result, a read that has never settled, and a
  failure after an empty result.
- Failed Insights and Week so far reads set their flags, `insightsSettledEmpty` is false while
  failed, and Retry clears them (`app/test/ui/overview/overview_view_model_test.dart`). Both reads
  stay null while the analysis computes (`app/test/ui/overview/overview_content_test.dart`). The
  failure copy and the Retry button have no widget test.
- Recent entries never exceeds 4 and sorts newest first
  (`app/test/ui/overview/overview_view_model_test.dart`).
- 'View History' is shown for nonempty, empty and section-loading Recent entries, and requests the
  History page (`app/test/ui/overview/overview_screen_test.dart` for the request; the shown states
  have no widget test).
- Coming up excludes dates at or beyond 42 days
  (`app/test/ui/overview/overview_view_model_test.dart`).
- The column count follows the layout mode, the shell presentation, the window width and the 220 dp
  column floor. Waterfall placement picks the shortest column or the least wasteful column pair
  for each card. Every kind has a span of one (`overviewColumnSpan`), and the rule for a span of two
  is tested on the pure placement function and `OverviewWaterfallColumns`
  (`app/test/ui/overview/overview_grid_placement_test.dart`).
- Overview renders its slots in stored order and uses three columns on open and on desktop at 1250 dp
  or wider, two columns on narrower desktop windows and one column on phone or while a sheet covers
  the shell. The column rule is covered by `app/test/ui/overview/overview_grid_placement_test.dart`;
  the shell-scope wiring has no widget test.
- The 'Set a monthly cap' link is shown only without an unscoped budget, and tapping it emits
  `OverviewBudgetsRequested` (`app/test/ui/overview/overview_screen_test.dart`,
  `app/test/ui/overview/overview_view_model_test.dart`). Overview's `requestBudgets` step is consumed
  and cleared (`app/test/ui/overview/overview_view_model_test.dart`).
- Money opens at the Budgets segment from Overview, selects the Money destination and mounts no budget
  detail (`app/test/ui/shell/destination_lifetime_test.dart`). The segment provider keeps its value
  while Money is selected and resets to Accounts after Money is left
  (`app/test/ui/accounts/money_segment_test.dart`).
- With an Edit entry sheet over Overview without a cap, a tap on the link only dismisses the sheet:
  no budgets step is emitted and the destination does not change
  (`app/test/ui/overview/overview_recent_edit_test.dart`).
- This month sums committed spent, income and net for the current calendar month, dated-ahead entries
  included, captions the month name and carries the net kind for its colour
  (`app/test/ui/overview/overview_content_test.dart`, group 'This month': 'sums the seed month into
  caption and signed figures', 'counts only the current month, dated ahead included').
- A transfer-only month shows zero figures with the transfer net kind
  (`app/test/ui/overview/overview_content_test.dart`: 'a transfer-only month still shows zero figures').
- An empty month carries its caption and no figures. The 'No entries this month' copy has no widget test
  (`app/test/ui/overview/overview_content_test.dart`: 'an empty month has a caption and no figures').
- This month stays pending until the period read is current for the Ledger revision, and Today and This
  month both wait during a pending refresh
  (`app/test/ui/overview/overview_content_test.dart`: 'stays pending while analysis computes and rows still
  show', 'shows Today as loading until it catches up with the ledger').
- A failed period read sets the failed flag, and Retry recomputes. The failure copy and the Retry button
  have no widget test (`app/test/ui/overview/overview_view_model_test.dart`: 'failed Today and This month
  reads are flagged and Retry recomputes').
- A day rollover reads the new month with the day
  (`app/test/ui/overview/overview_view_model_test.dart`: 'This month rolls over to the new month with the day').
- A stored `thisMonth` renders once in stored order, and a replaced list without it removes the card.
  This has no widget test.
- AC6, the This month card is untappable, has no test. The owner skipped it.
- The Edit Overview draft derives `shown` and `hidden`, moves a card within shown, hides a card by
  moving it past the Hidden header, shows a card at its drop position, keeps kinds without a card at
  their exact index when shown cards are reordered (and in their relative order when a card is
  hidden or shown), reports `canApply` false when nothing is shown, restores the
  fifteen-kind default and applies itself to the other display preferences unchanged
  (`app/test/ui/overview/overview_edit_draft_test.dart`, groups 'shown and hidden', 'move within
  shown', 'move shown to hidden', 'move hidden to shown', 'moves that change nothing',
  'restoreDefault and applyTo'). An injected fifth card kind appears in `hidden` ('an injected fifth
  card kind appears in hidden'), which proves that a future card shows up in the editor with no
  other edit.
- Account balances behavior is covered by tests that assert values and never layout:
  `app/test/ui/overview/overview_account_balances_mapping_test.dart` (the rows, breakdown, note,
  chosen pocket row, dropped binned and unknown items, the empty result, the choices and the toggle),
  `app/test/ui/overview/overview_view_model_test.dart` (the rows follow the chosen preference, the
  rebuild count, the picker step and `setChosenAccounts`) and
  `app/test/ui/overview/overview_slots_test.dart` (the card, its place after `comingUp` in the defaults
  and a saved list that does not gain it). The card and picker layout have no widget test.
- Savings pocket behavior is covered by tests that assert values and never layout:
  `app/test/ui/overview/overview_savings_pocket_mapping_test.dart` (the name and balance, the null
  cases, the groups and their order, the omitted pockets and the empty result),
  `app/test/ui/overview/overview_view_model_test.dart` (the seed, the stored pocket, binning, restoring
  and purging with the stored ID unchanged, the picker step and `setSavingsPocket`) and
  `app/test/ui/overview/overview_slots_test.dart` (the card, its place after `spendingOverTime` in the
  defaults and a saved list that does not gain it). The card and picker have no widget test.
- `requestEditOverview` emits `OverviewEditOverviewRequested`
  (`app/test/ui/overview/overview_view_model_test.dart`: 'requestEditOverview emits an edit-overview
  request').
- On phone, dragging a grip reorders the list without dismissing the sheet, and Done saves the new
  order to `overviewWidgets`. Dragging a card into Hidden and then tapping outside discards the draft
  and leaves `overviewWidgets` unchanged
  (`app/test/ui/overview/overview_edit_sheet_test.dart`, seeded with every card kind). Both
  cases assert preference values and the presence of the sheet only.
- The sheet shows Shown and Hidden as two separate sections, each with a heading, a tray surface and
  an empty-state hint row that is a drop target (`overviewEditShownHint`, `overviewEditHiddenHint`).
  The rendered-to-draft index mapping in `_EditLayout`, including a drop past the Hidden heading
  and a drop onto the Shown hint, has no unit test because the class is private.
- Budget watch lists the top three category budgets with the Budgets list strings, excludes an
  unscoped budget, stays pending until current for the Ledger revision and reads the month of today
  when the Budgets month is changed (`app/test/ui/overview/overview_content_test.dart`, group 'Budget
  watch'). Its forecast chips without 'at this pace', the headline counts (two with the unscoped
  budget and three without it) and the allowance-only rows without a baseline are covered by
  `app/test/ui/overview/overview_budget_watch_view_model_test.dart`. The same file covers the pending
  state and the failed flag when both analysis reads are blocked or fail, and isolates the forecast
  read alone (pending, from an older revision, failed) through `forecastReadOverride`
  (`app/test/support/forecast_read_queries.dart`). The headline wording (singular, plural, none and no baseline) is covered by
  `app/test/ui/overview/overview_budget_watch_headline_test.dart`. The track, chip and headline
  layout have no widget test. `openBudget` emits `OverviewBudgetRequested` for an existing budget
  (`app/test/ui/overview/overview_view_model_test.dart`, group 'Budget step').
- A Budget watch row opens that budget in Money on a phone, 'View budgets' opens the Budgets list
  without a selection, and a row tap selects the budget in the open layout pane
  (`app/test/ui/shell/destination_lifetime_test.dart`: 'Budget watch row opens that budget in Money on
  a phone', 'Budget watch View budgets opens the Budgets list without a selection', 'Budget watch row
  selects the budget in the open layout pane'). `BudgetsFlow` selects a budget requested before or
  while it is mounted and selects nothing without a request
  (`app/test/ui/budgets/budget_list/budgets_flow_pending_selection_test.dart`).
- Card statement eligibility, the nearest-cut order with name and ID ties, the cut-day boundary, the
  absence of a cap and the memoized read are covered by `app/test/ledger/analysis_payable_cards_test.dart`.
  Each row's statement equals `readCardStatement(accountID:)` for its card (same file).
- The Card statement mapping (money, '12 days' and '1 day', 'Closes 15 October', read order, empty in and
  empty out) is covered by `app/test/ui/overview/overview_card_statement_mapping_test.dart`.
- The Card statement view state carries one row for the owing card with figures from the read, stays
  present while the analysis cache is pending, and is empty for a ledger where the card owes nothing
  (`app/test/ui/overview/overview_content_test.dart`, group 'Card statement').
- `overviewSlotFor` returns a widget for `cardStatement` while pending, when empty and with rows
  (`app/test/ui/overview/overview_slots_test.dart`, group 'overviewSlotFor cardStatement').
- The Card statement row layout, the 'No card statements to pay.' line and the absence of a tap target
  have no widget test.
- The Top categories mapping keeps read order and caps at three rows, negates amounts and sizes bars
  relative to the top row, captions '<Month> so far', keeps the symbol and saved colour of a
  category, renders one or two rows unpadded, maps an empty breakdown to no rows with the caption, and
  keeps the History labels for Uncategorized and transfer buckets
  (`app/test/ui/overview/overview_top_categories_mapping_test.dart`).
- The Top categories view state ranks the seed expense categories (Dining, Groceries, Transport) with
  their amounts and bar ratios, keeps the caption with no rows for an income-only month and an empty
  month, stays null while the analysis computes, and reads the month of today when the Budgets month
  changes (`app/test/ui/overview/overview_content_test.dart`, group 'Top categories'). A failed
  breakdown read sets a `SectionFailed` `topCategories`, and Retry recomputes it
  (`app/test/ui/overview/overview_view_model_test.dart`: 'a failed breakdown read is flagged and Retry
  recomputes'). `requestTrends` emits `OverviewTrendsRequested` (same file).
  The zero-net-month empty copy follows from the read's positive-amount filter and has no Overview
  test, and neither do the failure copy and the Retry button.
- The Spending over time mapping keeps the twelve slots in order, labels each month with its initial and
  its full name and year, titles the range (including a range that crosses the year end), sums each
  slot as a double, and reports an all-zero spread as empty with its range and months kept
  (`app/test/ui/overview/overview_spending_over_time_mapping_test.dart`).
- The Spending over time view state fills twelve months for the seed ledger ending in October, places a
  30 September expense in the September slot, is empty with its range for an empty ledger and for a month
  with only income, stays null while the analysis computes, and reads the month of today when the Budgets
  month changes (`app/test/ui/overview/overview_content_test.dart`, group 'Spending over time').
- Tapping 'Open Trends' on the Spending over time card selects the History destination with Trends on top
  (`app/test/ui/shell/destination_lifetime_test.dart`: 'Spending over time Open Trends opens History with
  Trends on top'). This is a navigation widget test, kept because a logic test cannot prove the route.
- The Spending over time failure copy, the Retry button, the empty copy and the static bars have no
  widget test. The static chart has no test added by this change.
- Tapping 'Open Trends' selects the History destination with Trends on top and leaves
  `shellNavigationProvider` consumed (`app/test/ui/shell/destination_lifetime_test.dart`: 'Top
  categories Open Trends opens History with Trends on top'). This is a navigation widget test, kept
  because a logic test cannot prove the route.
- These behaviors have no widget test: the docked presentation on open and desktop, the 'Edit
  Overview' header action opening the sheet, Done disabled while nothing is shown, Restore default
  in the sheet, the two sections and their headings and hint rows, a drag from Hidden into Shown, a
  drag onto either hint, and the visual separation of the sections. The draft rules behind them are
  covered by the unit tests above. Restart persistence rests on
  `displayPreferencesProvider.notifier.replace` and the preferences store round trip
  (`app/test/settings/display_preferences_provider_test.dart`).
- The save notice is absent for `clear` and present with the same copy for `retrying` and
  `failedWillRetry` (`app/test/ui/overview/overview_notices_test.dart`,
  `app/test/ui/overview/overview_notices_view_model_test.dart`). The save state starts at `clear` and
  takes each value it receives (`app/test/boot/save_state_test.dart`), and the store's error handler
  feeds it through `appBootProvider` (`app/test/boot/providers_test.dart`, 'saveStateReceivesASaveStateFromTheStore').
- The plan notice's title and body for one plan, the count form for several plans, the Review and
  Dismiss labels and actions, the dismissal that survives disposing the notices provider, the re-show on
  a new missed date and a plan that blocks after a dismissal showing only itself are covered by the two
  notice test files.
  `reviewPlans` emits `OverviewPlansRequested`
  (`app/test/ui/overview/overview_view_model_test.dart`, 'reviewPlans emits a plans request'). `openAt(MoneySegment.plans)` selects Money on Plans (`app/test/ui/accounts/money_segment_test.dart`).
- No test covers the slot widget, the card rendering, a tap on Review or Dismiss, or the `BootChrome`
  route from Review to Money on Plans as one path. Each piece above is covered alone.
