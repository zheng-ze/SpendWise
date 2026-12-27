# Accounts UI

Last reconciled: 2026-12-27

## Feature overview

The Accounts screen, hosted by the Accounts segment of Money, and its account/pocket forms.
The screen groups active accounts by type with pockets nested under their parent, shows card accounts as payable/outstanding two columns, and derives net
worth from `Accounting.netWorth`. Tapping an account row pushes the Transactions screen scoped to
that account and its pockets. Forms exist for creating accounts and pockets and for editing a source,
including posting a balance-adjustment delta entry.

## Money host

`MoneyFlow` hosts Budgets, Accounts and Plans in that order and mounts only the visible segment.
`moneySegmentProvider` is an autoDispose `NotifierProvider<MoneySegmentNotifier, MoneySegment>` that
defaults to Accounts and is kept alive by `AppShell`. `shellNavigationLifetimeProvider`
(`app/lib/ui/shell/shell_navigation.dart`) resets the segment to Accounts whenever the selected
destination is not Money, so Money always opens at Accounts after the destination is left. The
segmented control writes the segment value. `ShellNavigator.openMoney(segment)` sets the segment and
selects the Money destination. The segment is kept while Money is unmounted, so a caller outside
Money lands on that segment; the Overview "Set a monthly cap" link opens Budgets this way, and the
Overview plan notice's Review
action opens Plans this way (`overview-ui.md`). Switching segments unmounts
the previous segment and resets its state.
`MoneyFlow` passes a `MoneyHeader` to the segment root, and each segment renders it at the top of
its own root page (`HeaderedPage`), so the header is part of the segment and a route pushed over the
root, such as a scoped Transactions screen, covers it and owns its own heading. The header shows
Money and one segmented control; only Budgets shows the month selector. Accounts supplies Add
account; Plans supplies no header action and no floating action. On open and desktop, `MoneyFlow`
resolves one `ClosablePane` from the visible segment only: `budgetPaneProvider` for Budgets,
`planPaneProvider` for Plans, and none for Accounts. It passes that pane to `PaneHost`, and a
`PopScope` closes it on system Back, so a segment that supplies no pane never intercepts Back.
`MoneyFlow` also supplies the feature links: `onEntryOpened` for Budgets and the `registerBuilder`
that builds the scoped Transactions screen for Accounts (see `ui-framework-mvvm.md`, UI layers).
(`app/lib/ui/money/money_flow.dart`, `app/lib/ui/money/money_header.dart`,
`app/lib/ui/money/money_segment.dart`, `app/lib/ui/budgets/budget_detail/budget_pane.dart`,
`app/lib/ui/plans/plan_detail/plan_pane.dart`, `app/lib/ui/common/layout/pane_host.dart`,
`accounts_flow.dart`, `accounts_screen.dart`)

The Budgets month choice (`budgetsMonthChoiceProvider`) is an autoDispose provider watched only by
Budgets views and the Budgets month selector in the header. It falls back to the month of today and
resets when Budgets is unmounted, that is, when another segment or destination is selected. Plans
has one presentation owner in Money; Settings has no recurring-plan entry.

## Plans segment

`PlansFlow` (`app/lib/ui/plans/plan_list/plans_flow.dart`) hosts the Plans segment. Its root is a "Next up"
tray of plans sorted by next occurrence, with a count aside and one `MedallionRow` per plan whose
leading `DateBadge` shows the next date (`plans_list_view.dart`, `plan_list_view_model.dart`). The
root has no Add plan control, no Edit/Done toggle and no swipe delete: plans are created only from
Repeat in Add entry. The empty state and the load error (Try again invalidates the provider) use the
shared `EmptyState` and `AsyncValueView`.

A row tap calls `selectPlan`, which sets `selectedPlanProvider` (`plan_selection.dart`, an autoDispose
`IdSelectionNotifier`). On phone, `PlansFlow` pushes `PlanDetailScreen` through the shared
`SelectedDetailController`. On open and desktop, `planPaneProvider` returns a `ClosablePane` with a Close
control, and `MoneyFlow` shows it in the right pane. The detail content (`plan_detail_content.dart`)
shows the signed amount, frequency, and key-value rows for Next, Account, Category (or To for a
transfer), Started, Last added and Ends, followed by Edit plan and Delete plan. The view model is
`planDetailViewModelProvider`, an autoDispose family keyed by plan ID.

Edit plan opens the AppSheet form in `app/lib/ui/plans/plan_form/plan_form.dart` (`showPlanFormSheet`, header "Edit plan", footer
"Save plan", no Cancel) through one `SheetSession` owned by `PlansFlow`. Delete plan asks through
`showDestructiveConfirmation` with the title "Delete the <name> plan?" and the body "Entries it already
added stay in History.", then deletes only the plan. On open and desktop, the list uses
`OpenSplitLayout` (3:2) only when `plansWideComposition` is true, which means no sheet and no selection.
The secondary column then holds the Plans cash flow tile, and no floating action is shown.

Plans cash flow tile: `PlansCashFlowTile` (`app/lib/ui/plans/plan_cash_flow/`) is a `Tray` titled
"Spendable after plans" with the aside "Next 30 days". `plansCashFlowViewModelProvider` is an autoDispose
provider of `PlansCashFlowNotifier`, which watches `todayProvider`, reads
`AnalysisQueries.readPlansCashFlow()` and maps the result through the pure `plansCashFlowTile` function
into a `PlansCashFlowTileView?`. The mapping returns null, and the tile is hidden, when the ledger has no
plans, when no active account is eligible as spendable, or when the read has no value yet (loading or
error). The tile shows:

- a headline with the end balance of the 30-day window and a sub-line "On <day month>, from <amount> today",
  which gives the date of the end balance and the balance today;
- a static fl_chart step line (`PlansCashFlowLineChart`, touch disabled) with a dashed horizontal line
  at today's balance, a dot at the lowest point in the `selectedMark` colour, and three date labels
  under the plot (today, the middle day, the last day, formatted like "3 Oct");
- a caption "Lowest balance: <amount> on <day month>", with " (today)" appended when the lowest point is
  today;
- one `MedallionRow` per plan occurrence in the next 30 days, with a `DateBadge`, the plan name, the
  signed amount and an effect line: "Charged to <card>" for a non-transfer expense plan sourced from a card, "Credited to <card>" for a
  non-transfer income plan into a card,
  otherwise "Moves <account>".

The tile ends after the per-plan rows; it has no footnote and no per-plan card notes.

The value axis comes from `plansCashFlowAxis`, which picks a nice step and returns whole-number bounds
that enclose the data without forcing zero. The two axis labels are formatted by `formatWholeAmount`
(`app/lib/ui/format/money_format.dart`). The spendable account set and the occurrence rules are domain
behaviour; see `recurring-plans-and-accounting.md`.

Placement: `PlansRoot` watches `plansCashFlowViewModelProvider`. When `plansWideComposition` is true, it
passes `PlansCashFlowColumn` as the `OpenSplitLayout` secondary and gives the list no tile. In every
other composition, including phone and any open or desktop layout with a sheet or a selection, it
passes the view to `PlansListView`, which places the tile inline after the "Next up" tray and its helper
line. The empty state never shows the tile.

Needs-attention notices: above the "Next up" tray the list shows one `NoticeCard` per blocked plan
(`LedgerState.blockedPlans`, see `recurring-plans-and-accounting.md`). `planAttentionNotices`
(`plan_attention.dart`) maps each blocked plan to a title ("<name> missed <date>", with "and N more
dates" when several are due), a reason and actions, ordered by first missed date, then name, then id;
`plans_list_view.dart` renders them. Actions follow the cause: a category in the bin offers
"Restore <name>" with "Change category"; an unavailable or kind-mismatched category offers "Change
category"; an account or pocket in the bin offers "Restore <name>"; a zero amount or a permanently
deleted account offers "Delete plan". A blocked plan's row caption is "<frequency> / Needs attention".
Overview shows a separate summary notice for the same blocked plans (`overview-ui.md`). Dismissing that
notice on Overview does not change these per-plan notices.

`PlanListNotifier.runAttentionAction` re-reads the blocked plan, then restores the category or holder
and sweeps with `ledger.resolvePlans`. Change category and Delete plan emit list steps, which
`PlansFlow` consumes through `ref.listenManual`: Change category opens the Edit plan sheet, and Delete
plan uses the same confirmation as the detail path and clears the selection only when that plan's
detail is shown. Edit plan has a Category row after Account for income and expense plans (the picker is
filtered to the plan kind; transfers hide the row), and saving runs `resolvePlans`.

## Net worth trend tile

`NetWorthTrendTile` (`app/lib/ui/accounts/net_worth_trend/`) is a `Tray` titled "Net worth trend" with the
12-month range as its aside (for example "Nov 2025 - Oct 2026"). `netWorthTrendViewModelProvider` is an
autoDispose `NetWorthTrendNotifier` that watches `todayProvider`, reads
`AnalysisQueries.readNetWorthSeries()` (cached by day and ledger revision, backed by the domain
`netWorthSeries`) and maps it through the pure `netWorthTrendTile` function into a
`NetWorthTrendTileView?`. The mapping returns null, and the tile is hidden, below two valued months and
while the read has no value. The tile shows:

- the label "Assets minus cards" with the sub-line "Now, <day month>", and the signed latest net worth as
  the headline, coloured by sign;
- a change line "<signed amount> over <n> months, <signed percent>" where n is the number of months
  between the first and last valued month (one fewer than the points; "1 month" in the singular); the
  percent is omitted when the series change has none (first value not positive);
- a static fl_chart line (touch disabled) with one month initial under each point and the last point
  (now) as a dot in the `selectedMark` colour, and a legend ("Net worth" line, "Now" dot).

The label block and the headline share a `Wrap`, so in a narrow column the headline drops below the
label instead of squeezing it. When net worth over all entries differs from the last series value (an
entry is dated after today and its account counts toward net worth), the tile ends with the note
"Excludes dated-ahead entries"; the summary card counts such entries and the series does not.

The value axis encloses the data with a ten percent pad and has no labels. Placement: `_AccountsList`
uses `OpenSplitLayout` (3:2) when the layout is open or desktop and no sheet is presented
(`wideComposition`, shared with the summary card) and the tile has a view; `NetWorthTrendColumn` is then
the right column, which #322 fills further. The split list drops its right padding and the column drops
its left padding, so the gap is the split's 10px. On phone, folded, with a sheet presented, or while
the tile is hidden, `NetWorthTrendSection` sits inline after the summary card and adds its bottom gap
only when it shows. (`net_worth_trend_view_model.dart`, `net_worth_trend_mapping.dart`,
`net_worth_trend_tile.dart`, `net_worth_trend_constants.dart`, `accounts_screen.dart`,
`packages/analysis/lib/queries/net_worth_series_query.dart`)

## Key files

- `app/lib/ui/accounts/accounts_view_model.dart`, `accounts_flow.dart`, `accounts_screen.dart` -
  the screen view model, Flow, and screen.
- `app/lib/ui/common/accounts/account_sections.dart`, `app/lib/ui/accounts/account_row.dart` -
  section grouping and row rendering. `account_sections.dart` also holds `accountsInMoneyListOrder`,
  the one function that orders the active accounts in the Money list order.
- `app/lib/ui/accounts/account_form/` - the New Account / New Subpocket sheet.
- `app/lib/ui/accounts/source_edit/` - the Edit Account / Edit Subpocket sheet.
- `app/lib/ui/accounts/account_fields.dart`, `account_fields_card.dart`, `account_form_frame.dart` - the
  name/type/statement-day/balance state, setters and fields card, and the Save sheet frame, shared by
  both forms.
- `app/lib/ui/common/pickers/` - the account type and day pickers.
- `app/lib/ui/plans/` - the Plans segment (see "Plans segment").
- `app/lib/ui/accounts/net_worth_trend/` - the Net worth trend tile (see "Net worth trend tile").
- `app/lib/ui/plans/plan_cash_flow/plans_cash_flow_view_model.dart`, `plans_cash_flow_mapping.dart`,
  `plans_cash_flow_axis.dart` - the autoDispose notifier and provider, the pure tile mapping, and the
  pure axis computation.
- `app/lib/ui/plans/plan_cash_flow/plans_cash_flow_tile.dart`, `plans_cash_flow_column.dart`,
  `plans_cash_flow_constants.dart` - the tile widgets, the open-layout right column, and the named copy
  and visual constants.
- `packages/domain/lib/src/accounting.dart` - `accountTotal`, `netWorth`, `balance` (see
  `recurring-plans-and-accounting.md`).


## Module interactions

`AccountsNotifier` is an `autoDispose` provider scoped to the mounted Accounts view. Its `build` is
synchronous, so the screen has no loading state, and a failed build ends in `AsyncError` and shows an
error state. It derives sections and net-worth as pure functions of `LedgerState`, listens to the
ledger itself (the listener is removed in `onDispose`) and recomputes on each change, carrying the
expanded account across recomputations through its previous `state.value`. Card
figures come from the domain `cardStatement` with an injected `now`, so they are testable without the
system clock. Delete = archive to the recycle bin; the dialog shows the referencing-entry count.

`accountsInMoneyListOrder(LedgerState)` is the single source of the Money list order: accounts grouped
by type in the fixed section order, and accounts within a type in `LedgerState.activeAccounts` order (by
name). It returns accounts only; a caller reads each account's pockets in `activePockets` order (by
name). `accountSections` calls it, and so
does the Overview Account balances mapping (`overview-ui.md`), so the card rows and the Accounts
sections never disagree. The Overview card calls the function directly and does not read
`AccountsNotifier`, which is scoped to the Accounts view.

`accountSections` (`app/lib/ui/common/accounts/account_sections.dart`) builds each card row's `CardAmounts`
from the domain `cardStatement` through `_cardAmounts`: `payable`, `cycleAmount` and `nextCut`. A card
for which `cardStatement` returns null (no statement day, or not active) falls back to
`max(0, -accountTotal)` payable with null `cycleAmount` and `nextCut`, and the row shows no cycle
caption. The statement contracts live in
[recurring-plans-and-accounting.md](recurring-plans-and-accounting.md#card-statements)
(`packages/analysis/lib/read_models/card_statement.dart`). The legacy app-side `card_math.dart` is gone.

## Navigation

The Accounts Flow owns the Accounts segment's nested navigator. Tapping an account row pushes the
scoped Transactions screen, which `AccountsFlow` builds through its required `registerBuilder`; the
"Excluding subpockets" and per-pocket expanded rows push narrower scopes. Account headers and pocket
rows offer Edit by swiping start-to-end or using the Edit custom semantic action; it opens the
source-edit form for that exact holder ID. AccountsFlow tags each scoped Transactions route with its
preferred source. Shell Add reads the source on demand from the live Accounts Navigator, which
`MoneyFlow` and `AccountsFlow` share through `accountsNavigatorKeyProvider`
(`app/lib/ui/money/money_flow.dart`); `activeMoneySourceProvider` returns the preferred
source of the top route and caches nothing. The
getter returns no source for any destination other than Money, for Budgets and Plans (the Accounts
Navigator is not mounted), roots and untagged routes. Leaving the Accounts segment unmounts its Navigator and any scoped stack.
A scoped stack route is a `MoneyTransactionsRoute`, which carries `preferredSourceId` as a typed field.
(`app/lib/ui/money/money_flow.dart`: `activeMoneySourceProvider`,
`app/lib/ui/accounts/money_navigation.dart`: `MoneyTransactionsRoute`, `scopedRegisterSourceId`)

Account and source-edit forms use root `showAppSheet` routes, which resolve their own presentation
from the layout mode. `showAccountFormSheet` and `showSourceEditFormSheet` call `showFormSheetThenInvalidate`
(`app/lib/ui/common/sheets/show_form_sheet_then_invalidate.dart`), which captures the exact route and
waits for `route.completed` before invalidating the form provider. Installed/exiting AppSheet occupancy
comes from the shared `sheetOccupancyProvider`; callers set no manual presentation flag.
Accounts root actions have no detail to shift, so forms remain right-docked on open and desktop
and bottom sheets on phone. Nested account type, day and parent AppSheets inherit coverage
through their nearest non-AppSheet predecessor. The page slot's stable isolation wrappers keep
Money, Budgets and Accounts Flow State mounted while a budget detail shifts under another sheet.
(`app/lib/ui/accounts/account_form/account_form.dart`, `source_edit/source_edit_form.dart`,
`app/lib/ui/common/sheets/sheet_presentation.dart`, `app/lib/ui/common/sheets/app_sheet_route.dart`,
`app/lib/ui/common/layout/pane_host.dart`)

## Screens and flows

- **Accounts root** - no header row (the Money header owns the title and the `+` that opens the account
  form); a responsive three-metric summary card matching History (`Net worth`, `Assets`, `Owed`),
  configured from `netWorth` with income/expense amount styling; and a grouped list. The shared card
  measures the metrics and uses History's responsive composition in constrained panes.
  Sections group active accounts by `AccountType` in the fixed enum
  order Cash, Checking, Savings, Cards, Prepaid, Investment, Insurance, Other, Loan, Overdraft, skipping
  empty types. Loan and Overdraft sections are ordinary sections with a signed subtotal header and the
  same pockets, expand and swipe edit/delete as other types.
  Non-card rows show `accountTotal`; card rows show `cardStatement` payable with the caption "Cycle
  \<amount\> / Closes \<day month\>" (`cycleAmount` and `nextCut`). The card section header shows the
  sum of payable and the sum of cycle amounts. Expanding one account shows an
  "Excluding subpockets" row and one row per pocket. Swipe start-to-end edits the account or pocket;
  swipe end-to-start opens a "Delete \<name\>?" dialog with body "N transactions keep this name".
- **Card statement** - payable, cycle amount and next cut come from the domain `cardStatement`
  (statement day clamped into short months); see
  [recurring-plans-and-accounting.md](recurring-plans-and-accounting.md#card-statements).
- **Account form** - segmented Account | Subpocket (Subpocket disabled when no pocketable accounts
  exist; pocketable = active, non-card, sorted by name - cards cannot hold pockets). Account mode:
  name, type picker (all `AccountType` values), statement-day picker (1–28, cards only),
  optional opening balance.
  Subpocket mode: name, parent account picker presented by `AppPickerSheet` with the live Accounts
  sheet presentation; choosing a parent updates the form and dismissing the picker keeps its current
  selection. Apply an async picker result only while the originating form route is active and its
  transition is complete. `AppPickerSheet` supplies picker bodies with a transparent `Material`
  ancestor. Save: `addAccount` (statement day only for cards),
  then `setOpeningBalance` if the balance ≠ 0 (posts the synthetic excluded opening-balance entry);
  Subpocket: `addPocket`. Its labelled rows are `FormSheetRow`
  (`app/lib/ui/common/inputs/form_sheet_row.dart`), shared with the Plan and Budget forms.
- **Source edit form** - reached from an account-header or pocket-row Edit action. Name; for
  accounts a balance section (allows negatives) whose edit posts a "Balance adjustment" entry for the
  delta with `includeInAnalysis: false` (no delta produces no entry); toggles "Transfers in count as
  expenses" (`incomingTransfersAsExpenses`) and, accounts only, "Include in net worth".

## Gotchas and invariants

- Statement-cut date math is clamped, never allowed to overflow into the next month, with a test
  matrix across 28/29/30/31 × {Feb, Feb-leap, 30-day, 31-day}.
- Editing a balance does not rewrite history: it posts a synthetic excluded delta entry, keeping the
  running balance replay-consistent.
- Cards cannot hold pockets, guarded in both UI and controller.
- `netWorth` splits by sign of the computed total, not by account type; pockets never count at top
  level. `recurring-plans-and-accounting.md` §4.4
- The domain normalizes `statementDay` on `addAccount`/`updateAccount` (clamp to 1–28, non-card →
  `null`); the account-form and source-edit pickers already constrain cards to 1–28, so the clamp
  is a backstop. The caller-supplied pocket set is dropped on `addAccount` and restored on
  `updateAccount` (`ledger-and-money-model.md`).
- The source-edit `updateAccount` call preserves the account's existing lifecycle, so the
  pocket-demotion cascade is not triggered by the edit; it fires only when an archive/delete moves
  the account to a less-alive lifecycle (`ledger-and-money-model.md`).
- Balance editing posts a `balanceAdjustment` system entry with `includeInAnalysis: false`; a zero
  delta posts nothing.

## Requirements

- Sections group active accounts by type in a fixed order (Cash, Checking, Savings, Cards,
  Prepaid, Investment, Insurance, Other), skipping empty types. The order comes from
  `accountsInMoneyListOrder`, which Overview Account balances shares.
- Card payable is clamped at 0; outstanding excludes transfers and out-of-window entries.
- Balance editing posts a `balanceAdjustment` system entry (`includeInAnalysis: false`) for the
  delta; no delta produces no entry.
- Delete archives to the recycle bin and shows the referencing-entry count.
