# Budgets

Last reconciled: 2027-01-01

## Feature overview

A monthly spending cap the user sets against one category or, if unscoped, against every category.
A budget has exactly one `Decimal` limit that applies to every month, past, current and future.
Editing the limit replaces it. Budgets are pure configuration; they produce facts (entries) only
indirectly, via the spend math `packages/analysis` runs against analysis items.

## Key files

- `packages/domain/lib/src/budgets/budget.dart` - the `Budget` model: `id`, nullable `categoryID`
  and the single `Decimal limit`.
- `packages/domain/lib/src/ledger_state/mutators/ledger_state_budgets.dart` - the budget mutators on
  `LedgerState`: create, update the limit, delete, duplicate-guard, and the category sweep.
- `app/lib/ui/budgets/budget_list/` - budget list view model, `budget_form.dart` and its view model,
  `budget_category_picker.dart`, `budget_scope_options.dart`, and `budgets_flow.dart`. The card,
  list cards, allowance text, forecast track and status line that Overview also uses are in
  `app/lib/ui/common/budgets/`.
- `app/lib/ui/common/budgets/budget_list_cards.dart` - `budgetListCards` and `BudgetListCard`:
  the one formatter from category budget rows to row strings (name, amounts, status, over limit,
  allowance and forecast chip), used by the list view model and by Overview's Budget watch. Each
  card carries the track `marks` from `budgetTrackMarks`, the one pure function that turns spend,
  limit and the optional projection into the fill, forecast line and limit line positions.
  `budgetAllowanceNote` builds the allowance note, and `budgetRowForecast` returns the forecast
  `chip` and `chipOver`. The forecast line and limit line come from `budgetTrackMarks`, not from
  `budgetRowForecast`. A `BudgetForecastCopy` argument selects one of two wordings, `budgets` for
  the list and `budgetWatch` for Budget watch.
- `app/lib/ui/common/budgets/budget_allowance_text.dart` - `BudgetAllowanceText`, the allowance
  or Over budget text, drawn in the expense colour when the row is over budget.
- `app/lib/ui/common/budgets/budget_forecast_track.dart` - `BudgetForecastTrack`, the progress
  fill with the forecast line and the taller limit line overlaid at the positions `budgetTrackMarks`
  gives, and `BudgetForecastChip`, the chip
  holding On pace or the Over by text.
- `app/lib/ui/budgets/budget_list/budget_forecast_legend.dart` - `BudgetForecastLegend`, the legend
  that explains the fill, the forecast line and the limit line.
- `app/lib/ui/budgets/budget_list/budget_selection.dart` - `selectedBudgetProvider`,
  `pendingBudgetSelectionProvider`, the handoff that opens a budget from outside Budgets
  (`ShellNavigator.openBudget` writes it).
- `app/lib/ui/budgets/budget_detail/` - the detail screen, pane, view model,
  `budget_edit_actions_sheet.dart`, `budget_limit_edit_sheet.dart` with
  `budget_limit_editor_view_model.dart`, whose loading and load-error states come from the shared
  `FormSheetAsyncHost`. The edit actions sheet opens through `showPickerAppSheet` and lists
  `ChoiceTile`s.
- `app/lib/ui/budgets/budget_amount_input.dart` - the amount input shared by both amount sheets.
- Shared helpers Budgets uses: `app/lib/ui/common/sheets/sheet_presentation.dart`
  (`sheetPresentationOf`, the layout-mode to `AppSheetPresentation` mapping),
  `app/lib/ui/common/base/id_selection.dart` (`IdSelectionNotifier`, behind `selectedBudgetProvider`),
  `app/lib/ui/common/navigation/selected_detail_controller.dart` (`SelectedDetailController`, phone
  page and owners), `app/lib/ui/common/sheets/sheet_session.dart` (`SheetSession`),
  `app/lib/ui/common/feedback/destructive_confirmation.dart` (`showDestructiveConfirmation`), and
  `app/lib/ui/common/sheets/form_sheet_load_states.dart` (`FormSheetAsyncHost`, composed of `FormSheetLoading` and `FormSheetLoadError`), and
  `app/lib/ui/common/inputs/form_sheet_row.dart` (`FormSheetRow`, the labelled row in the Add form).
- `packages/analysis/lib/budgets/budget_spend.dart` - the spend math: `budgetItems`,
  `budgetSpend`, `monthExpenseSpend`, the shared `budgetCountsItem` predicate, and
  `derivedAllSpendingCap`, the derived All spending cap used by both the overview and the forecast.
- `packages/analysis/lib/budgets/budget_counted_entries.dart` - `BudgetCountedEntry`,
  `budgetCountedEntries`, and `budgetCountedTotal` associate counted expense contributions with
  their original entries.
- `app/lib/ui/budgets/budget_detail/budget_counted_entry_list.dart` - the day-grouped list of
  counted entries and its expense day totals.
- `packages/analysis/lib/budgets/budget_overview.dart` - pure `budgetsOverview` projection (All
  spending cap, ranked category budgets, and a per-row `BudgetAllowance`: `DailyAllowance` or
  `OverBudget`).
- `packages/analysis/lib/budgets/budget_forecast.dart` - pure `budgetForecasts` projection (month-end
  forecast per budget, the All spending representation and the over-pace count).
- `packages/analysis/lib/budgets/budget_detail.dart` - pure `budgetDetail` projection with twelve
  month slots.
- `packages/analysis/lib/queries/budgets_query.dart`, `budget_detail_query.dart` - the `BudgetsQuery`
  and `BudgetDetailQuery` reads.

## Module interactions

Budgets live in the domain as config and are mutated through `Ledger` like any other row, so they
participate in the normal change stream and persistence. Spend math is **not** in the domain; it
lives in `packages/analysis` under `lib/budgets/` (ADR-0042 as amended: out of the domain, in the pure Dart analysis package rather than the app layer), as pure functions over `LedgerState`
and `AnalysisItem`s.

`AnalysisQueries.readBudgets(month:)` supplies the Budgets overview, and
`readBudgetDetail(budgetID:, displayedYear:, selectedMonth:)` supplies the detail projection. Both are
memoised mixed reads (see [ledger-runtime.md](ledger-runtime.md)). `readBudgetForecasts()` supplies the
forecast at today, also as a memoised mixed read (see Forecast below). The list view model consumes
`readBudgets` and `readBudgetForecasts`. `BudgetDetailNotifier` (`budget_detail_view_model.dart`) consumes `readBudgetDetail`
and computes the counted entries itself from the live ledger.

`MoneyFlow` hosts `BudgetsFlow` in the Money Budgets segment (`app/lib/ui/money/money_flow.dart`) and
supplies its required `onEntryOpened`, which the counted entry rows call. `budgetPaneProvider`
returns a `BudgetPaneFactory` that `MoneyFlow` calls with the same callback.
`selectedBudgetProvider` (`app/lib/ui/budgets/budget_list/budget_selection.dart`) is the single
selected-budget state, a nullable budget ID held by the shared `IdSelectionNotifier`. The list writes
it on a tap, `budgetPaneProvider` reads it to supply the open/desktop pane through `MoneyFlow`, and
`BudgetsFlow` hands it to a `SelectedDetailController`, which reconciles one phone detail page against it.

Overview's Budget watch reads `readBudgets` for the current month and formats rows through the same
`budgetListCards` the list uses. A row tap there opens a budget through `ShellNavigator.openBudget`, which
sets `pendingBudgetSelectionProvider` and then opens Money at Budgets; see the selection handoff under
Provider and subscription lifetime and [overview-ui.md](overview-ui.md).

## Budget model

- **Uniqueness.** At most one budget per category, and at most one unscoped (no-category) budget at
  a time. Creating a budget on a category that already has one, or a second unscoped budget, is
  rejected with `CategoryAlreadyBudgeted`. (`ledger_state_budgets.dart` `_validateCategoryUniqueness`)
- **One limit.** A `Budget` holds `id`, `categoryID` and one `Decimal limit`. The limit applies to
  every month, so activity recorded before the budget existed counts against it and a changed limit
  applies to past and future months alike. No creation month, month-specific value or record of past limits
  exists.
- **Category scope.** A budget names a single category or none (covers every category). A category's
  parent rollup and single-nullable scope are inherent to the model.

## Mutators - `ledger_state_budgets.dart`

All amounts are `Decimal`; both mutators reject a limit `<= 0` with `ZeroAmount`.

- **`addBudget(String? categoryID, Decimal limit)`** - validates the category reference
  (`UnknownCategory` for missing, `InactiveReference` for inactive; null is the unscoped slot), then
  uniqueness (`CategoryAlreadyBudgeted` when a budget already exists for that category or the
  no-category slot), then the limit (`ZeroAmount`). Returns `[UpsertBudget(budget)]`.
- **`updateBudgetLimit(String rawBudgetID, Decimal limit)`** - normalizes the id, throws
  `UnknownBudget` on a missing id, then `ZeroAmount`, then replaces the limit and returns
  `[UpsertBudget(updated)]`. It always upserts.
- **`deleteBudget(String rawID)`** - hard delete, no tombstone: plans are regenerable config and so
  are budgets. Normalizes the id; a missing id returns `[]`, else `[DeleteBudget(id)]`.
- **`_removeBudgetCategorized(categoryID)`** - removes every budget for a category. Category purge and the
  dereference sweep call it, whether the purged row is removed or kept as `referenceOnly`.

**Invariant.** Clause 16 requires every budget's category to resolve. Clause 17
(`_assertBudgetLimitPositive`, `ledger_state_invariants_budgets.dart`) requires every stored budget to
have `limit > 0` and fails with "budget <id> has a nonpositive limit". `LedgerState.replaying` runs
the invariants, so load rejects a nonpositive limit. Clause 19 (`_assertBudgetScopeUnique`) requires at
most one budget per scope, including one overall budget; replay rejects a second budget for a scope.

## Spend math (packages/analysis)

`budgetCountsItem` is the shared predicate for analysis items that count against a budget for a month:
items dated in the month's half-open window whose kind is expense. An unscoped budget matches every
such item. A category budget matches items whose bucket is its category or a direct child of it.
`budgetItems` selects items with this predicate, `budgetSpend` sums them, and `monthExpenseSpend`
sums every expense item in the month. There is no carry-over between months and no threshold logic in the spend math.
The budget form is create-only: an existing limit is edited from the budget detail through the
limit editor.

`budgetCountedEntries(budget, month, state)` calls `classify` once for each ledger entry,
using all money-source ids. It filters the resulting items through `budgetCountsItem`, omits entries
with no matching items, and returns one `BudgetCountedEntry` per contributing entry. Each row holds
the original entry and the sum of its matching expense contributions as a `Decimal`.
`budgetCountedTotal` folds those row amounts. Classification supplies the analysis inclusion gates
and transfer reclassification; the budget projection shares the same month and category predicate
as `budgetSpend`. (`packages/analysis/lib/budgets/budget_counted_entries.dart`, `budget_spend.dart`)

Transfers treated as expenses count toward an unscoped budget through their expense items, which
carry a synthetic transfer bucket. A transfer that produces only income contributes no row; a transfer between two flagged
accounts appears once with its expense contribution. Category-scoped budgets exclude these
transfer items. (`packages/analysis/test/budget_counted_entries_test.dart`)

Lean theorems cover this math, `classify` and `derivedAllSpendingCap`, and generated cases run the
Dart functions against the model (`proofs/README.md`, Budgets). A change to one of these functions
updates the model in the same change.

## Detail rows and totals

`BudgetDetailNotifier.build` recomputes `countedEntries` synchronously from the live ledger on every
build, using `budgetCountedEntries` for the selected month. The headline spend is
`budgetCountedTotal` over those same rows, and remaining is the selected limit minus that spend, so
rows and totals reconcile by construction, including transfers treated as expenses. Rows are never
retained.

Only the asynchronous projection (the twelve month slots and the budget's one limit) is retained. While a refresh is pending or has failed, the detail keeps the last accepted projection
for the same budget, month and displayed year, and the chart may briefly lag the rows.
The detail ViewModel classifies its read with the shared `readinessOf`
(`app/lib/ui/common/base/section_state.dart`): failed, loading, or ready only when the read is ready
and current for the Ledger revision.
`BudgetDetailProjection.belongsTo` discards a retained projection when the displayed month or year
changes or the ledger instance is replaced.

The chart is the shared `MonthBarChart` (the Trends chart: baseline, `MonthBars`, one-letter month axis cells) plus a dashed horizontal limit line at the budget's limit, and the selected-month summary
compares spend against the same value (`BudgetDetailProjection.limit`, `_ChartTray` in
`budget_detail_content.dart`). The limit does not depend on the displayed year or the selected month.
The detail shows no limit-changes row and no chart caption.

The detail always shows the summary, the year selector and the chart. When no counted entry falls in
the selected month, only the entries section shows the empty copy, whether the budget has entries in
other months or none at all (`budgetDetailPresentation`, `budget_detail_presentation.dart`). There is
no whole-budget fresh state. The entries section always shows the selected month's label (for example
"OCT 2026 ENTRIES"), including above the empty copy, so the selected month stays visible when the
month has no entries. A month with no data draws no bar in the chart, selected or not, and tapping
its column still selects it; the month label above the empty copy is the selection cue.

`BudgetCountedEntryList` groups rows by `startOfDayUtc(entry.date)` and displays days newest first.
Each day header shows the negative folded expense contribution for its rows. It builds its own rows
the way History does: `TransactionCell.register` inside a `SwipeRow`, with a tap that calls `openEditEntry`
for that entry id (the Edit entry sheet) and a swipe that deletes through the live ledger. A row whose entry no longer
exists in the live state is skipped. The shared `EntryRow` is not involved. Rows use the original
transaction presentation, so a transfer can display its original positive amount while contributing
to a negative expense day total. (`budget_counted_entry_list.dart`,
`app/test/ui/budgets/budget_detail/budget_detail_view_model_test.dart`)

## Provider and subscription lifetime

`budgetsListViewModelProvider` is an autoDispose provider whose `build` is synchronous: the list has
no loading state, section data that has not arrived is `overview == null` and renders as
section skeletons, and a failed build shows `LoadErrorView` through `AsyncValueView`, whose Try again action invalidates the provider. The notifier keeps no ledger or
analysis cache reference of its own and rebuilds through its watched `analysisQueriesProvider`,
`budgetsMonthProvider`, `todayProvider` and `selectedBudgetProvider`. `selectedBudgetProvider` is an autoDispose
notifier holding the selected budget ID or null. It watches no query. `select` sets the ID and `clear`
removes it. `budgetDetailContextProvider(budgetID)` and `budgetDetailViewModelProvider(budgetID)`
are autoDispose families. The mounted Budgets views keep these providers alive, so leaving the
Budgets segment or the Money destination disposes them and a later visit starts with no selection.
`budgetsMonthChoiceProvider` and `budgetsMonthProvider` (`budgets_month.dart`) are autoDispose too:
the month choice is null until the user picks a month, `budgetsMonthProvider` falls back to the month
of `todayProvider`, and the choice resets to the current month once Budgets is left (see
`app/test/ui/budgets/budget_list/budgets_month_test.dart`).

**Selection handoff.** `pendingBudgetSelectionProvider` is a kept-alive `IdSelectionNotifier`, so a
request survives while Money is unmounted. `selectedBudgetProvider` is autoDispose and cannot be set
before Money mounts. `BudgetsFlow` listens to the pending provider from `initState` with
`fireImmediately`, and applies a non-null ID after the frame (provider writes are not allowed during
build): if the pending value is still that ID, it clears the pending provider and calls
`selectedBudgetProvider.notifier.select`. A request made before Budgets mounts and one made while it is
mounted both select that budget, and no request selects nothing
(`app/test/ui/budgets/budget_list/budgets_flow_pending_selection_test.dart`).

**Selection and presentation.** A tray tap always sets `selectedBudgetProvider`. Open and desktop
present the selected budget as a pane; only phone uses a managed root detail page. Selection survives
fold and unfold. The shared `SelectedDetailController` owns that phone page. `BudgetsFlow` builds it
with the selection provider, a page builder for `BudgetDetailScreen`, the owners hook and the retire
hook. The controller schedules post-frame reconciliation on selection, mode and installed AppSheet
occupancy changes and on mount.

`reconcileNow` reads the current selection and mode and compares the desired phone budget with the
tracked route. An existing matching phone page remains in place when a sheet opens. Otherwise it
removes the old managed page as a presentation-only change, then pushes a new phone page only while
its navigator context exists and no AppSheet remains installed or exiting. The last-sheet completion
notification schedules reconciliation, which re-reads selection and mode before pushing. Folding
therefore cannot put a new phone page above a live sheet. Unfolding removes only the managed phone
page and preserves selection. (`app/lib/ui/common/navigation/selected_detail_controller.dart`: `reconcileNow`,
`_scheduleReconcile`, `_pushPage`, `_removePage`)

The page's completion clears selection only when the selected budget still matches that page's
budget ID; Flow-owned removals are exempt through `_flowRemovedPages`, and a completed old route cannot
clear a different selection. Back or swipe-back on the phone page, empty-space pane dismissal, pane
Back and replacement of the ledger instance clear selection. Replacing the ledger instance clears
selection through the controller's ledger listener. Flow disposal removes its tracked page after the
frame, and the autoDispose selection provider resets with it. (`selected_detail_controller.dart`:
`_clearSelectionWhenPopped`, `_removePageAfterFrame`)

**Owners.** While a selection exists, `BudgetsFlow._openOwners` supplies two subscriptions for that
budget, which the controller opens: the context and the detail view model (its Steps). They open when the
selection is set, are replaced when it changes to another budget, and close when it clears. Fold and
unfold preserve them while the Flow stays mounted. Disposal closes them, and a later Flow mount
starts with no selection. The detail view model is therefore alive for as long as a
budget is shown, and the context (month and year) survives conversion. The pane title and subtitle come
from `budgetPaneHeaderProvider` (`budget_pane.dart`), which reads the ledger and the context only;
`MoneyFlow` does not watch the detail view model. `BudgetPaneBody` is the pane's consumer of detail
state.

The pane has no Close button. Tapping empty Budgets list space outside every category and All
spending tray clears selection on open or desktop while no AppSheet is installed or exiting. The
complete tray, including padding and the All spending title, handles selection; Add actions retain
their own behavior. System Back
clears selection through a `PopScope` in `MoneyFlow` that applies while Budgets is shown with a pane
on open or desktop. Covering routes pop first. Phone retains page Back.

The Edit flow is owned by one `_EditSession` (see "Edit flow and sheets"). Showing another budget or
clearing selection, and disposing the Flow, retire the session and remove its current sheet route. The
controller's shown-budget hook (`onShownChanged`) retires the session. Replacing the ledger instance
clears selection, which then reaches the same hook.
(`app/lib/ui/budgets/budget_list/budgets_flow.dart`: `_detail`, `_openOwners`, `dispose`;
`app/lib/ui/common/navigation/selected_detail_controller.dart`: `_show`, `_ledgerSubscription`;
`app/lib/ui/money/money_flow.dart`, `app/test/ui/budgets/budget_list/budgets_pane_test.dart`)

## Step ownership

The list Step belongs to the list provider. The budget form and the limit editor each emit their own sealed Step (`BudgetFormStep`, `BudgetLimitEditorStep`), which `BudgetsFlow` listens to while their sheet is open.
Opening a detail is no longer a Step: a tap selects the budget, and reconciliation presents it. Detail
Steps are handled by the Flow only for the shown budget.

`BudgetEditRequested` replaces the former `BudgetLimitEditRequested`. It carries no payload, so a
Step never holds a stale limit. `BudgetDetailNotifier.requestEdit` emits it only when the
budget exists. When the Flow handles it, `_handleDetailStep` checks, in order, that the Step is a
`BudgetEditRequested`, the budget is the shown one and a navigator context exists. It then drops it when an `_EditSession` is already open, and returns when the live limit or the
ledger is missing. The limit editor reads the limit current when it opens. The list-level `handleStep` ignores `BudgetEditRequested`; only `BudgetFormRequested` opens
the Add form. `BudgetsListViewModel.deleteBudget` and the former `applyLimit` hook no longer exist;
the limit editor and the detail view model write to the ledger directly. Form Steps and
category-picker continuations belong to the open `_FormSession`.
(`budgets_steps.dart`, `budgets_flow.dart`: `handleStep`, `_handleDetailStep`, `_handleFormStep`,
`app/test/ui/budgets/budget_list/budgets_flow_test.dart`)

## Add form and category picker

The Add budget form (`showBudgetFormSheet`) and the category picker (`showBudgetCategoryPickerSheet`)
are `AppSheet`s presented through `showAppSheet`, whose route maps the shell layout mode to
`AppSheetPresentation.phone`, `open` or `desktop` (`sheetPresentationOf`) and re-resolves it live. The form
is `AppSheetVariant.form` with `dragToDismiss` and no Cancel button.

`BudgetFormNotifier` is an autoDispose `AsyncNotifier` family keyed by `BudgetDraftKey`, a
new-identity object created per open. It builds from the live ledger and preselects
`AllSpendingChosen` unless an unscoped budget exists, in which case the scope is empty and the
Category row shows "Choose". `canSave` requires a scope and a positive parsed amount. `save` calls
`ledger.addBudget`, then emits `BudgetFormSaved`; a `LedgerError` is kept in the state. The form has
three visible states:

- **Loading** - a spinner and "Loading" while the notifier builds.
- **Load error** - an error alert with the reason and a "Try again" primary button, which calls
  `retry` (`ref.invalidateSelf`). The provider's own auto-retry is disabled.
- **Save failure** - the loaded form stays open with an error alert built from
  `friendlyLedgerErrorMessage`.

`BudgetScopeChoice` is a sealed type with `AllSpendingChosen` (category ID null) and
`CategoryChosen(categoryID)`; both define value equality. `budgetScopeOptions(LedgerState)` lists
All spending first, then active expense categories as roots sorted by name, each followed by its
active children. An option is disabled when a budget already covers that scope, which mirrors the
domain uniqueness rule. The picker returns the chosen `BudgetScopeChoice`, and the Flow applies it
with `applyPickedScope`.

`BudgetAmountInput` shows the limit with the label "Monthly limit / SGD". When `usesBudgetAmountPad`
is true (any presentation except desktop) it renders a read-only display and the sheet passes a
`BudgetAmountPad` (`NumberPad`) as the `inputSurface`; on desktop it renders an `AmountField` with
autofocus and no pad. The limit editor uses the same input.

`_FormSession` (in `budgets_flow.dart`) holds the `BudgetDraftKey` and a `SheetSession`, which carries
the form's exact `AppSheetRoute`, the Step listener, the provider subscription and the retired flag. `_openBudgetForm` returns
immediately when a session exists, so Add is single-flight. The session ends at `route.completed` through `_endFormSession`, which calls `SheetSession.end` to close
the subscription and clear the field, so the Flow does not accept a second Add during the exit animation. `BudgetFormSaved` calls `SheetSession.dismiss` on the
exact form route: `pop` when the route is current, `removeRoute` when the picker covers it, so the picker
is never closed in its place. After the picker returns, the choice applies only when the Flow is mounted,
the session is still current and the form route is still active. Flow disposal ends the session's
subscription and drops it. (`budgets_flow.dart`: `_openBudgetForm`, `_handleFormStep`, `_pickScope`,
`_endFormSession`; `app/lib/ui/common/sheets/sheet_session.dart`; `budget_form.dart`,
`budget_form_view_model.dart`, `budget_scope_options.dart`, `budget_amount_input.dart`)

## Edit flow and sheets

The detail Edit action calls `requestEdit`, which opens the Edit actions sheet before anything else.
`showBudgetEditActionsSheet` is an `AppPickerSheet` titled "Edit budget" with two rows, "Change
limit" and "Delete budget", and returns a `BudgetEditAction`. Dismissing it returns null.

`_EditSession` holds the budget ID, the ledger instance captured at start and a `SheetSession`, which
carries the current sheet route, the editor subscription and a `retired` flag. `_handleDetailStep` creates it, so the session is
single-flight, and ends it in a `finally`. `_editStillValid` runs at two points: after the action
sheet returns an action, and after the delete dialog returns. It requires the Flow to be mounted, the
session not retired, the same budget shown, the ledger instance unchanged
and the live limit still present. The change-limit path has no recheck after its await, because the
limit editor writes through its own view model. The Flow pushes the next surface (the limit editor
sheet or the delete confirmation) in the same continuation that receives the action, before any
further await, so there is no gap in which the shell uncovers the pane.

- **Change limit.** `_openLimitEditor` builds a `BudgetLimitDraftKey` (budget ID and initial limit
  read from the live ledger) and listens to `budgetLimitEditorViewModelProvider(draftKey)`. The
  sheet is an `AppSheetVariant.form` titled "Change limit" with a "Save" button and the shared
  `BudgetAmountInput`. `BudgetLimitEditorNotifier` formats the initial limit as plain text,
  `canSave` requires a positive amount, and `save` calls `ledger.updateBudgetLimit` and emits
  `BudgetLimitEditorSaved`; a `LedgerError` stays in the state as an alert. On `BudgetLimitEditorSaved` the Flow
  dismisses the session's exact route. The session ends when that route
  completes.
- **Delete.** Ownership of deletion is `BudgetDetailViewModel.deleteBudget`, which does nothing
  when the notifier is unmounted or the budget is missing and otherwise calls
  `ledger.deleteBudget`. `_confirmDelete` reads the retained title from the detail state and shows
  `showDestructiveConfirmation`, an `AlertDialog` titled "Delete the <title> budget?" with the
  body "Your entries stay as they are. Only the limit is removed." and Cancel and a destructive
  Delete button. It presents through `showConfirmation`, a plain modal route on the root
  Navigator that `SheetOccupancy` does not track, so the pane does not shift for it. After
  confirmation and a final `_editStillValid` check, the Flow calls `deleteBudget`, clears
  `selectedBudgetProvider` and reconciles the page, so a local delete leaves the detail directly.

`SheetSession.retire` marks the session retired, closes the editor subscription and removes the
current sheet route after the frame ends, so removal never runs inside a provider notification or
tree finalization. It runs when the controller reports a shown-budget change or clearing (a ledger
instance change clears selection first), and on disposal.
(`budgets_flow.dart`: `_handleDetailStep`, `_editStillValid`, `_openLimitEditor`, `_confirmDelete`,
`_endEditSession`; `app/lib/ui/common/sheets/sheet_session.dart`; `budget_edit_actions_sheet.dart`,
`budget_limit_edit_sheet.dart`, `budget_limit_editor_view_model.dart`, `budget_detail_view_model.dart`)

## Shown budget disappears

When the shown budget disappears from the ledger (a purged category or another
screen), `BudgetDetailNotifier` returns `BudgetDetailPhase.deleted`, which renders
nothing. The Flow listener on `budgetDetailViewModelProvider` sees that phase for the shown budget
and clears the selection, so the phone page is removed and the open pane closes. No deleted page
exists. A local delete ends the same way: `showDestructiveConfirmation` returns only after the
dialog route has finished its exit animation (it awaits the route's `completed`), then
`_confirmDelete` calls `deleteBudget()`, clears selection and reconciles the page in the same
synchronous turn.
(`budgets_flow.dart`: `_clearSelectionWhenMissing`, `_confirmDelete`;
`budget_detail_view_model.dart`: `BudgetDetailPhase`)

## Overview projection

`budgetsOverview` builds the Budgets overview for one month.

- **All spending cap.** If an unscoped budget exists, the cap is its limit. Otherwise the cap is
  the sum of the limits of configured category budgets whose parent category has no configured
  budget. With neither, the cap is null.
- **Spent so far.** All expense items in the month, regardless of any budget scope.
- **Allowance.** Each category budget row and the All spending cap carry a `BudgetAllowance`, which
  is null, a `DailyAllowance` or `OverBudget`. The basis is the row's whole-month spend through its
  own limit (the cap for All spending), including entries dated after today. The allowance is null
  when All spending has no cap, when today is not in the selected month, and on the final day of the
  month when spend is at or below the limit. Otherwise, once spend passes the limit the allowance is
  `OverBudget`, which includes the final day. Spend exactly at the limit is still within budget:
  `DailyAllowance.perDay` is the limit minus spend divided by the number of calendar days after
  today, at a scale of 12 digits, so it is zero. No amount is floored at zero, because a spend past
  the limit yields `OverBudget` and never a negative amount.
- **Ranking.** Category budgets sort by exact spend/limit descending, compared by cross
  multiplication rather than a rounded ratio. Ties break by trimmed, lowercased category name, then by
  normalized budget id.
- **Failure.** A budget with a missing category makes the read fail rather than returning a partial
  overview. A nonpositive limit cannot occur because invariant clause 17 rejects it at load.

## Track scale and limit line

`budgetTrackMarks({spend, limit, projected})` gives each track its marks. The track end is
`max(limit, spend, projected)`, so the scale is `max(1, spend/limit, projected/limit)`. The fill sits at
spend over the track end and the forecast line (when a forecast exists) at the projection over the
track end, in the expense colour when the forecast is over. The limit line sits at limit over the track
end, in the neutral text colour, taller than the track so it never reads as the forecast line, and
appears only when the track end passes the limit. Spend exactly at the limit and a forecast at or
below it keep the limit as the track end with no limit line. A row over its limit with no forecast
still gets the rescaled fill and the limit line. The legend lists "Fill: spent" always, "Line:
month-end forecast" when a forecast exists and "Line: budget limit" when the limit line is drawn.
Budgets list rows, All spending and Budget watch rows share this through `budgetListCards`.

## Forecast

`budgetForecasts` (`budget_forecast.dart`) projects each budget's month-end spend for the current month.
`readBudgetForecasts()` evaluates it at today and reads `firstRecordMonth` inside the gated evaluation.

- **Formula.** Projected month-end spend is spent through today plus the budget's monthly average times
  the days after today over the days in the month. The monthly average is the budget's total over the
  baseline months divided by their count. The code computes one exact numerator, spent through today
  times n times D plus B times r, divides it by n times D, and rounds once. Here n is the baseline
  month count, D the days in the month, r the days after today and B the budget's baseline total.
- **Baseline.** The baseline is the complete months among the 11 months before the current month,
  counted from `firstRecordMonth`. The current month is never complete, so it never enters the baseline.
  A complete month with no expense counts as zero. A forecast is produced only when at least 3 months
  are complete (`usualMinimumCompleteMonths`). Below that threshold `allSpending` is null,
  `categoryBudgets` is empty and the over-pace count is 0, while `completeMonthCount` and `hasBaseline`
  report how many months were complete. Rows then show no forecast line or chip, and they keep the
  allowance, which does not depend on the baseline.
- **Spent through today.** Spent through today counts expense items dated from the first of the month
  through today. Entries dated after today are excluded, because the projection adds the average for
  the remaining days. The Budgets screen's spend (`budgetsOverview`) counts the whole month, so the two
  figures differ when the current month holds entries dated after today. Budgets rows show whole-month
  spend in the fill, amounts, status, allowance and Over budget. Only the forecast line and chip come
  from the projection, which counts spend through today. An entry dated later in the month can
  therefore put the fill past the line or show Over budget beside On pace. No consumer shows
  `spentSoFar` as a figure.
- **Cents.** Each money figure is rounded once, half away from zero, to cents. A projection equal to the
  limit at cents is On pace. A projection that exceeds the limit by less than half a cent is therefore
  On pace, even though its exact value is above the limit. Over by is `projected` minus the limit when
  `projected` is greater than the limit, and null otherwise.
- **All spending.** An unscoped budget supplies the All spending forecast with its own ID and limit.
  Without one, the cap is `derivedAllSpendingCap` in `budget_spend.dart`, the same function the overview
  uses, and the forecast carries a null budget ID. Only one of the two appears, and the unscoped budget
  never appears in `categoryBudgets`. The All spending forecast uses all expense spend for spent through
  today and the all-expense baseline. A derived cap counts toward the over-pace count when it is over.
- **Over-pace count.** `overCount` counts the All spending forecast when it is over, plus each category
  budget that is over.
- **Ordering.** `categoryBudgets` is sorted by normalized budget ID and carries IDs, not names.

## Budgets list

`BudgetsRoot` reads `budgetsListViewModelProvider`, which watches the current effective month,
`todayProvider`, chart-colour preference, and `AnalysisQueries.readBudgets`. The query result supplies
the `BudgetsOverview` and category card data; the list view model maps category names, spend, limits,
remaining amounts, and utilization into presentation rows through `budgetListCards`
(`budget_list_cards.dart`), the same function Overview's Budget watch uses. The summary and category cards therefore
reflect the same overview projection. A failed query surfaces `AnalysisQueryResult.failure`, and so does a
failed forecast read, but only while the displayed month is the current month. `BudgetListError` owns the visible
retry action, which calls `AnalysisQueries.retry`. (`budgets_list_view.dart`,
`budgets_list_view_model.dart`, `analysis_queries.dart`)

The list view model also reads `readBudgetForecasts()`, which evaluates at today, and keeps the result
only when its month equals the displayed month and its source revision equals the budgets read's, so
a forecast from an older ledger revision never renders over a newer budgets read. Any other chosen
month therefore has no forecast parts. Each category row shows the forecast chip (On pace or Over by, with the wording of the
`budgets` copy) and the forecast line over its fill, together with its allowance note. The All
spending tray shows the same line, chip and allowance, and shows the legend ("Fill: spent",
"Line: month-end forecast", "Line: budget limit") only when its forecast or its limit line exists. The allowance note replaces the earlier
"From <date>" text. Overview's Budget watch formats its rows through the same function with the
`budgetWatch` copy.

The list has an **All spending** tray followed by **Category budgets**, whose category trays are
ranked by the overview's utilization order. Tapping the All spending tray (when an unscoped budget
exists) or a category tray selects that budget through `selectedBudgetProvider`. The selected tray uses
the selected border and fill. In open layout with a selection, the list uses one column. Otherwise open
layout uses two columns for multiple category trays, and phone and desktop use one column. While
any AppSheet is installed or exiting, the list hides its floating Add action in every mode, and in
open layout category trays use one column. This occupancy is exposed by `PaneScope.sheetPresented`
name and includes nested pickers. (`budgets_list_view.dart`, `budgets_list_view_model.dart`, `budget_overview.dart`)

Add budget is available from the empty-state action, from a compact labelled floating button when
budgets exist on phone/open layouts, and from a button above the list on desktop. The list reserves
scroll space for the floating button. The former list swipe-to-delete action and `ExpandingFab` are
removed; `BudgetsListViewModel.deleteBudget` was removed and budget deletion is reached only from the
detail Edit sheet. (`budgets_list_view.dart`,
`budgets_list_view_model.dart`; `app/lib/ui/common/navigation/expanding_fab.dart` was removed)

## Detail projection

`budgetDetail` returns twelve month slots for the displayed year. Each slot carries the month's spend,
the matching record count, and the period completeness. The summary reports the selected month's
spend and the budget's limit along with its category. An unknown budget id yields a detail with a null summary and no slots.

## Detail page and pane

In open and desktop layouts the selected budget appears in the shell's right pane. `budgetPaneProvider`
returns a factory for a `ClosablePane` whose `PaneDetail` is titled with the budget's category name
or Overall, whose subtitle is the selected month (both from `budgetPaneHeaderProvider`), whose only
header action is Edit, and whose body is
`BudgetPaneBody`, the shared `BudgetDetailContent` in one `ListView` without a second app bar. Empty list space closes the pane; the pane has no Close
control. `PaneDetail.onClose` is optional, and callers that supply it retain their Close control.
Phone shows the same content as a managed page, with a `PageHeader` (back control, title and a trailing Edit action
with the tooltip "Edit") instead of an app bar. Failed detail reads show the actual reason from `AnalysisQueryResult.failure`; the detail view model
has no local fallback re-evaluation. Both Edit actions call
`requestEdit`, which opens the Edit actions sheet (see "Edit flow and sheets"). A budget removed
elsewhere closes the detail (see "Shown budget disappears"). (`budget_detail_content.dart`,
`budget_detail_screen.dart`, `app/lib/ui/budgets/budget_detail/budget_pane.dart`)

## Sheet coverage

`PaneHost` shifts the current budget detail into the left column whenever a shell-covering
AppSheet is installed or exiting on open or desktop. Its stable page isolation wrappers hide the
list from focus, semantics and pointers while keeping the mounted Budgets Flow and its
Navigator. The detail keeps its keyed State through shifting. Clearing selection removes that
detail and exposes the list; restoring selection shifts the current detail, including a different
budget, while the sheet and draft remain. Only the mounted Budgets segment supplies a pane.
(`app/lib/ui/common/layout/pane_host.dart`, `app/lib/ui/money/money_flow.dart`)

`SheetOccupancy` distinguishes any installed/exiting sheet from shell coverage.
Each route records its predecessor through `didChangePrevious` and
`nearestNonSheetPredecessor` skips nested AppSheets. Registration lasts from installation through
`route.completed`; frame-coalesced occupancy restores the layout on the next build. Desktop
sheets always dock like open, using the route's own `MediaQuery` and the shared geometry after the
sidebar and safe insets; desktop presentation and input behavior remain desktop.
(`app/lib/ui/common/sheets/app_sheet_route.dart`,
`app/lib/ui/common/sheets/sheet_occupancy.dart`, `app/lib/ui/common/layout/pane_geometry.dart`)

The Add form, category picker, Edit actions sheet and limit editor are all `AppSheet`s, so they
register with `SheetOccupancy` and shift the pane. The delete confirmation is a plain modal
route and is not tracked. A sheet over a foreground root page leaves the shell unshifted, which
`app/test/ui/shell/shell_sheet_occupancy_test.dart` covers independently of Budgets. Budget sheets
dismiss through their captured exact route, because the Flow's `navigatorContext` can
target another Navigator. The Edit flow pushes the next surface from the action sheet's
pop-result continuation, before that route's `completed` fires, so sheet occupancy stays continuous.
The shared controller adds no timer or pane ownership to hide an asynchronous gap. (`budgets_flow.dart`: `_handleDetailStep`; `sheet_session.dart`: `dismiss`,
`app/lib/ui/common/sheets/app_sheet_route.dart`: `showAppSheet`, `AppSheetRoute`)

## Gotchas and invariants

- Budget spend math is deliberately outside the domain; a domain change must not introduce it.
- Deleting a budget removes the row entirely - no tombstone, no restore.
- Each month stands alone: spend compares to the one limit with no carry-over between months.
- The overview cap counts a category budget only when its parent category has no budget of its own, so a parent and its child are never added together.
- The derived cap adds the limit of a budget on a category excluded from analysis, unless its parent has a budget, although its spend is always zero. The budget form offers such categories.
- A delete confirmation dialog that is open when the ledger is replaced or the shown budget changes is not dismissed by session retirement. Its Delete then does nothing, because `_editStillValid` fails after the dialog returns. Nothing in the app can change the ledger while the dialog blocks the screen.
- `app/lib/ui/budgets/budget_list/budgets_flow.dart`: providers cannot be written during build, and the call can fire while the flow mounts. Retiring removes only the session's sheet route. An open delete confirmation is a plain modal route the Flow does not track, so it stays up and its Delete fails the gate without writing. Nothing can replace the ledger or change the shown budget while it blocks the screen.

## Requirements

- At most one budget per category and one unscoped budget at a time; duplicates are rejected.
  (`ledger_state_budgets.dart`)
- A budget has one limit that applies to every month, past, current and future; editing it replaces
  the value.
- Spend math stays out of the domain, in `packages/analysis` (ADR-0042 as amended).
- Budget delete is a hard delete with no tombstone.
- `addBudget` rejects `CategoryAlreadyBudgeted`/`UnknownCategory`/`InactiveReference`/`ZeroAmount`;
  `updateBudgetLimit` throws `UnknownBudget` or `ZeroAmount`. (`ledger_state_budgets.dart`)
- Invariant clause 17: every stored budget has `limit > 0`.
  (`ledger_state_invariants_budgets.dart`)
- Invariant clause 19: at most one budget per scope. (`ledger_state_invariants_budgets.dart`)
- `BudgetEditRequested` is payload-free. `BudgetsFlow` runs one `_EditSession` at a time, rechecks
  `_editStillValid` after the action sheet and after the delete dialog return, and retires the
  session on budget change (through the controller's shown-budget hook), ledger replacement and disposal. (`budgets_flow.dart:_handleDetailStep`)
- The Add form uses one `_FormSession` whose `SheetSession` ends at `route.completed` and dismisses its exact route.
  (`budgets_flow.dart:_openBudgetForm`)
- Budget deletion is owned by `BudgetDetailViewModel.deleteBudget` behind the budget-specific
  confirmation, which is the shared `showDestructiveConfirmation`; the list view model has no delete.
  (`budget_detail_view_model.dart`, `app/lib/ui/common/feedback/destructive_confirmation.dart`)
