# Trends & Category Detail UI

Last reconciled: 2026-12-19

## Feature overview

History opens a full-screen Trends page through its own `TransactionsFlow` navigator. Trends shows an
Expense/Income control, a Month by month/Year by year control, a period row with previous/next arrows (the shared `PeriodStepper`),
a bar chart with selectable axis labels, a selected-period headline, (month mode only) a Compared
with usual row, and a ranked category breakdown whose rows and chart blocks open Category Detail. Category
Detail keeps the incoming month or year fixed while route-local scope and trend controls project the
incoming-period totals and a selectable scoped trend from `AnalysisQueries`.

## Key files

- `app/lib/ui/stats/trends_flow.dart` and `trends_screen.dart` - the nested Flow and page; the Flow
  root resolves phone versus the shared open/desktop composition from `ShellPaneScope.mode` once.
  `TrendsScreen` owns the page scroller and a `PageHeader` titled "Trends" whose back control appears only when the Flow supplies `onBackPressed`.
- `app/lib/ui/stats/trends/` - `trends_intent.dart` (the route-owned intent notifier; the intent value, grid and page
  arithmetic live in `packages/analysis/lib/trends/trends_intent.dart` and `trends_calendar.dart`), `trends_projection.dart` (reads the `TrendsPageQuery` once and gates readiness),
  `trends_mapping.dart`, `trends_month_mapping.dart` and `trends_year_mapping.dart` (the pure mappers that format a `TrendsPage`),
  `trends_usual.dart` (Compared with usual copy), `trends_body.dart` (presentation variants),
  `trends_view_model.dart` (`TrendsViewModel` interface, `TrendsViewState`, `TrendsStep` and the
  `LedgerBackedNotifier`, typed scope action and named category source), `trends_breakdown_scope.dart`
  (route-lifetime scope state), `trends_scoped_presentation.dart` (coordinated breakdown/header/source),
  `trends_open_layout.dart` (shared open/desktop composition), `trends_shared_breakdown_card.dart`,
  `trends_category_averages.dart`, and the `trends_controls`, `trends_period_card`,
  `trends_state_views` widgets.
- `app/lib/ui/stats/trends/trends_tiles.dart` (`TrendsTiles`, whose four tiles are
  `SectionState`s, and the four tile content types), `trends_tiles_projection.dart`
  (`trendsTilesEndMonth` and `projectTrendsTiles`), the mappers `trends_movers_mapping.dart`
  (`mapCategoryMovers`), `trends_fixed_mapping.dart` (`mapFixedVsFlexible`),
  `trends_savings_mapping.dart` (`mapSavingsRate`) and `trends_day_of_week_mapping.dart`
  (`mapDayOfWeekPattern`), the cards `trends_category_movers_card.dart`,
  `trends_fixed_vs_flexible_card.dart`, `trends_savings_rate_card.dart` and
  `trends_day_of_week_card.dart`, and `trends_tiles_section.dart` (`TrendsTilesColumn` and
  `trendsTileCards`) - the Category movers, Fixed vs flexible, Savings rate and Day-of-week pattern
  tiles below the breakdown.
- `app/lib/ui/stats/category_detail/` - immutable route arguments, route-local scope and trend intent,
  synchronous query projection, scope/breakdown presentation, and the drill-down screen.
- `app/lib/ledger/analysis_queries.dart` - shared mixed-read entry points and revision-aware
  analysis ownership for Category Detail.
- `app/lib/ui/common/lists/flat_entry_sliver.dart` - the lazy selected-period entry list with
  tap-to-view and swipe-delete.
- `app/lib/ui/common/sheets/sliver_tray.dart` - the shared sliver tray used by the Category Detail
  trend card.
- `app/lib/ui/stats/helpers/slices.dart` - category slice and roll-up helpers referenced only by tests,
  retained for the Transactions versus analysis accounting contract.
- `app/lib/ui/format/analysis_bucket_name.dart` - `analysisBucketName` and `uncategorizedName`: the
  shared display name for a null (Uncategorized) or synthetic transfer bucket ID, used by slices.
- `packages/analysis/lib/read_models/classification.dart` - `rollUp`, with the filtering helpers in
  `analysis_item_list.dart` (see `recurring-plans-and-accounting.md`).
- `app/lib/ledger/analysis_cache.dart` - source-revision-stamped cache; ownership and acceptance
  contracts are in [ledger-runtime.md](ledger-runtime.md).

## Module interactions

`CategoryDetailNotifier.build` synchronously watches `analysisQueriesProvider`,
`ledgerSessionProvider`, `todayProvider`, and the route-keyed `categoryDetailIntentProvider`. It reads
one composite query, `CategoryDetailPageQuery`, built from the route's main ID, current scope,
incoming period and mode, and the trend intent. One evaluation resolves the incoming period, derives
`TrendsBounds` from its effective scope's `firstRecord`, takes the trend basis from them, and reads
the spread with its selected-period amount and entries in that effective scope. The result is a
`CategoryDetailPage` of domain values. The projection judges the one read with `unreadySectionOf`:
financial content appears only when it is ready at the current Ledger revision and its `today` matches
`todayProvider`. The `CategoryDetailViewState.body` is a `SectionState<CategoryDetailReadyBody>`.
Loading or failed replaces financial content, and Retry delegates to `AnalysisQueries.retry()`
(`app/lib/ui/stats/category_detail/category_detail_view_model.dart:CategoryDetailNotifier.build`,
`app/lib/ui/stats/category_detail/category_detail_projection.dart:projectCategoryDetailPage`,
`category_detail_trend_mapping.dart:mapCategoryDetailTrend`, `category_detail_body_mapping.dart:mapCategoryDetailBody`,
`packages/analysis/lib/queries/category_detail_page_query.dart`,
`packages/analysis/lib/category_detail/category_detail_page.dart:categoryDetailPage`,
`packages/analysis/test/category_detail_page_queries_test.dart`). Month-mode spread endpoints may be in
the future and include committed scoped totals and selected entries; the trend grid never places a
year-mode end after the current year, and `categoryDetailSpread` rejects one. The spread remains a
rolling endpoint read; the page requests December to obtain January through December
(`packages/analysis/lib/category_detail/category_detail.dart:categoryDetailSpread`,
`app/test/ledger/analysis_category_detail_query_test.dart`:
`future month endpoints are ready while future year endpoints fail`).

The auto-dispose `categoryDetailViewModelProvider` and
`categoryDetailIntentProvider` are keyed by unchanged `CategoryDetailArgs`. The ViewModel projects
shared query values and has no direct cache listeners or `AnalysisScan` use. Provider dependencies
own route lifetime; the shared session and `AnalysisQueries` retain refresh, replacement and cache
ownership (`app/lib/ui/stats/category_detail/category_detail_view_model.dart`,
`app/test/ui/stats/category_detail/category_detail_lifecycle_test.dart`,
`app/test/boot/category_detail_cache_retry_test.dart`).

Slices filter cache items by kind and window, roll up to main-category buckets with
`rollUp`, and sort by amount descending. Slice color comes from the category's
`colorHex`; Uncategorized and synthetic transfer buckets use the gray fallback, and take their names from
`analysisBucketName`. Treat-as-expense
transfers use synthetic buckets by destination account type (`app/lib/ui/stats/helpers/slices.dart`,
`packages/domain/lib/src/accounting.dart:classify`). Trends continues to own those slice
projections; Category Detail uses the pure evaluators behind `AnalysisQueries` instead of the former
`AnalysisScan` path.

## Trends period state

`trendsIntentProvider` (auto-dispose `Notifier<TrendsIntent>`, no watched dependencies) owns kind, mode,
requested spread end, requested selected period, remembered month and `followsCurrent`. It starts on
expense, month mode and the current month, ignoring History's selected month, and survives analysis
notifications, failures and Retry within one route lifetime. `trendsViewModelProvider` is an
auto-dispose `AsyncNotifier` using `LedgerBackedNotifier` and `StepEmitter`; it watches the intent,
`analysisQueriesProvider` and `todayProvider` and returns a `TrendsViewState` whose `body` is a
`SectionState<TrendsBody>`: `SectionLoading`, `SectionFailed`, or `SectionReady` holding
`TrendsEmptyBody` (ledger has no records) or `TrendsReadyBody`, and whose `step` is the pending
`TrendsStep`.
It reactively watches `breakdownChart`, `breakdownLevel` and `chartColours` through a selection of
`displayPreferencesProvider`. Each build copies category names, parent IDs and saved hex colours
from the ready Ledger into an immutable map for that revision (`TrendsNotifier.build`).
The shared month grid displays January through December and pages one calendar year at a time,
preserving the selected month within the year. Its bounds are the complete calendar years supported
by the runtime, -271820 through 275759, independent of first record, today, or an empty ledger.
Year mode retains three-calendar-year pages bounded by first record and the current year.
Computed clamps never rewrite stored intent: a genuine action adopts the displayed basis first.
Month to Year saves the month basis before applying year bounds. A mode-only round trip restores
that basis, including a month outside the year bounds. A successful explicit year-slot selection or
year-page action consumes the saved basis; Year to Month then applies the remembered month to the
effective selected year. Invalid slots and blocked paging preserve the saved basis
(`packages/analysis/lib/trends/trends_calendar.dart:TrendsContext.grid`, `trends_intent.dart:TrendsIntent`,
`packages/analysis/test/trends_intent_test.dart`, `trends_calendar_test.dart`,
`app/test/ui/stats/trends_period_test.dart`). One composite read, `TrendsPageQuery`, takes the
intent and breakdown level and returns a sealed `TrendsPage` (`MonthTrendsPage` or `YearTrendsPage`):
the first record, bounds and effective basis, the `TrendsPeriod` spread and summary, the selected
period's breakdown and, in month mode only, the usual comparison. It carries domain values with no
formatting and reports an empty ledger through `isEmptyLedger`. `projectTrends` reads it once, judges
readiness once with the shared rule (`app/lib/ui/common/base/section_state.dart:readinessOf`,
`unreadySectionOf`) and requires the page's `today` to equal `todayProvider` (otherwise loading,
because the queries clock and the provider are separate). A failed read gives `SectionFailed` and wins
over any value; a read that is not ready, or not current at the Ledger revision, gives `SectionLoading`,
which shows the skeleton. The mappers `mapMonthPage` and `mapYearPage` then format the page without
issuing a query. Their one injected seam, `TrendsMapping.readTiles`, runs only for a non-empty ledger
(`packages/analysis/lib/queries/trends_page_query.dart`, `summaries/trends_page.dart:trendsPage`,
`app/lib/ui/stats/trends/trends_projection.dart:projectTrends`, `trends_mapping.dart:TrendsMapping`,
`trends_month_mapping.dart`, `trends_year_mapping.dart`,
`packages/analysis/test/trends_page_queries_test.dart`, `app/test/ui/stats/trends_mapping_test.dart`).
Compared with usual copy
(higher, lower, same, zero baseline, elapsed-day and cross-year wording) is built in `trends_usual.dart`.
Retry calls `AnalysisQueries.retry()` only. (`app/lib/ui/stats/trends/`,
`app/test/ui/stats/trends_period_test.dart`, `trends_states_test.dart`, `trends_usual_test.dart`)

Both modes carry the sealed `TrendsPeriod` from the `TrendsPage` and store it as
the required, non-null `TrendsReadyBody.periodSummary`. Month mode carries a 12-month spread and a
ranked category breakdown over that window; year mode carries a three-calendar-year spread and a ranked breakdown
over the full three-year window. Both summaries include the first ranked `largestRow` and per-category
`CategoryPeriodAverages` across complete periods. Month mode also identifies the highest-total
complete positive month, while year mode identifies the highest-total complete positive year. In
year mode, years beginning before `firstRecordMonth` are excluded in full, and
`completePeriodCount` counts D8-complete calendar years. Average means are null when no periods are
complete. The aggregate, the selected breakdown and the usual comparison come from one evaluation, so
they cannot disagree on revision, spread or window (`app/lib/ui/stats/trends/trends_month_mapping.dart`,
`trends_year_mapping.dart`,
`app/lib/ui/stats/trends/trends_body.dart:TrendsReadyBody`,
`packages/analysis/lib/summaries/trends_period.dart:MonthTrendsPeriod`,
`YearTrendsPeriod`, `CategoryPeriodAverages`).

Only `TrendsReadyBody` carries the required `wholePeriod` payload (`TrendsWholePeriod`). Both month
and year projections call `projectWholePeriod` to build its breakdown from `periodSummary.breakdown`,
using the shared row projection and current display preferences. Its header carries the kind-specific
title, spread range and signed whole-period total. Insights contain at most two observations: the
largest category's name and share, then the highest complete month or year with its signed amount
(for example, `July 2026: -S$1,234.00`). Unavailable observations are omitted; when neither exists,
the empty message is `Not enough data`. Insights have no qualifier text
(`app/lib/ui/stats/trends/trends_whole_period.dart:projectWholePeriod`,
`app/test/ui/stats/trends_breakdown_projection_test.dart`). `TrendsInsightsCard` renders this payload's
Insights in the shared open/desktop composition; phone renders the selected-period breakdown
(`app/lib/ui/stats/trends/trends_insights_card.dart`,
`app/lib/ui/stats/trends/trends_open_layout.dart`).

The open and desktop shell modes share `TrendsOpenLayout`; the Flow root maps `ShellPaneScope.mode`
to phone or shared composition once. The shared layout puts kind, mode and period controls beside the
period chart in a full-width top card. Below it, at or above a 640 dp content width, the whole page
is one Overview waterfall (`OverviewWaterfall`, two columns, `rowGap` 0 because the cards carry their own top padding) whose cards flow into the shortest column
in the order shared breakdown, selected-period headline, chart-free Category averages, Insights,
Category movers, Fixed vs flexible, Savings rate, Day-of-week pattern. Category averages show
selected-period amounts against monthly or yearly averages and include Compared with usual only in
month mode. Below 640 dp the page is one column in the order shared breakdown, Insights, headline,
Category averages, then `TrendsTilesColumn` with the four tiles. The threshold also switches the top
card between controls beside the chart and stacked; it does not change shell mode. One page `SingleChildScrollView` contains the entire
composition. Phone keeps its own controls and renders, in order, the period card, the
selected-period breakdown and `TrendsTilesColumn` with the four tiles
(`trends_open_layout.dart:_TrendsOpenCards`, `trends_tiles_section.dart`,
`trends_screen.dart:_ReadyView`, `trends_flow.dart`).

The shared breakdown card switches between whole-period and selected-period rows. Its separate
auto-dispose `trendsBreakdownScopeProvider` defaults to `wholePeriod`; the typed ViewModel action
changes it within the Trends route lifetime. `resolveTrendsScopedPresentation` selects the matching
breakdown, header and `TrendsCategoryDetailSource` together. The control labels the selected scope
`Selected month` or `Selected year` according to mode. The shared card draws the saved donut or
category map and ranked rows; Category averages draws no chart. Scope state, scoped presentation and
average comparison logic are covered by `trends_breakdown_scope_test.dart`, `trends_scoped_presentation_test.dart` and
`trends_average_comparison_test.dart`.

The selected-period category breakdown uses the selected period, kind and level. The projection explicitly maps the
settings `BreakdownLevel` to the analysis `BreakdownLevel`. A failed breakdown read gives the error
body; pending reads or stale revisions give loading. A ready breakdown with no rows produces
`TrendsEmptyBreakdown` within the ready body, while an empty ledger has no breakdown in its empty
body. In month mode, `TrendsEmptyBody` still carries twelve selectable zero slots, the selected-period
headline and Compared with usual's `Not enough data`; paging remains available within runtime bounds.
`_EmptyMonthView` renders these controls alongside the empty-ledger message
(`app/lib/ui/stats/trends_screen.dart:_EmptyMonthView`, `app/test/ui/stats/trends_states_test.dart`:
`an empty ledger month carries selectable zero data and navigation`).
The page's selected breakdown covers the selected period, kind and level by construction. The mapper
carries the breakdown data
(`trends_mapping.dart:TrendsMapping.breakdown`, `trends_body.dart`, `trends_screen.dart`,
`app/test/ui/stats/trends_breakdown_projection_test.dart`).

History's top-categories projection consumes `readCategoryBreakdown` at expense/categories level.
History uses the selected month only; the ViewModel's calendar-year key is not reached by any UI.
The History ViewModel preserves query order and each share of the complete period total when it takes at most three rows.
It uses the same-window register read only to distinguish confirmed emptiness, never for analysis
amounts. Its loading, failure-before-stale-revision, compact and Retry behavior belongs to the
Transactions UI ViewModel (`transactions-ui.md`,
`app/lib/ui/transactions/top_categories_view_model.dart`).

`TrendsReadyBody.averageComparison` joins selected-period breakdown rows to
`periodSummary.averages.rows` by `(bucketID, mainBucketID, isDirect)`, preserving selected-row order.
A missing selected identity or duplicate identity in either input makes the projection return
`SectionFailed`. The header is `Monthly average` or `Yearly average`; a null mean displays as
`Unavailable`, a genuine zero as plain `0.00`, and other means as signed amounts
(`app/lib/ui/stats/trends/trends_average_comparison.dart`, `trends_projection.dart`).

The selected-period phone breakdown and shared scoped breakdown draw the saved chart (donut or
category map) at the saved level and colour mode, then ranked rows, each a shared `BreakdownRow`, with
swatch, name, a caption of `share / parent` and the
signed amount (an `AmountText.formatted`). A period with no records of the selected kind shows the empty card copy instead of chart
and rows. Colours resolve once per row through `CategoryPalette`; Direct rows use the parent's saved hex
with their own rank. The donut centre label is bounded to the hole, and row labels wrap inside the
card at phone width. A row with a navigation target shows a trailing chevron and a tap action; a row without
one has neither. Both charts forward the tapped item's index and never receive a selected index, so
`selectedMark` stays reserved for selection.

`TrendsBreakdownSection` accepts an optional `header` and `scopeControl`; a supplied scope control
requires a header and places its range and total above the rows. Category averages belong to
`TrendsCategoryAverages`
(`app/lib/ui/stats/trends/trends_breakdown_section.dart`,
`app/lib/ui/stats/trends/trends_category_averages.dart`). Loading, error with Retry and empty bodies
replace financial totals rather than displaying stale values (`trends_screen.dart`).

## Trends tiles

`TrendsReadyBody.tiles` is a required `TrendsTiles` holding `categoryMovers`, `fixedVsFlexible`,
`savingsRate` and `dayOfWeek`, each a `SectionState` that is `SectionLoading`, `SectionFailed` or
`SectionReady` with its mapped content. Both the month and the year mapper call
`TrendsMapping.readTiles`, which runs `projectTrendsTiles` only when the body is ready; empty, loading and failed
bodies make no tile reads (`app/lib/ui/stats/trends/trends_body.dart:TrendsReadyBody`,
`trends_projection.dart:projectTrends`, `trends_tiles_projection.dart:projectTrendsTiles`,
`app/test/ui/stats/trends_tiles_projection_test.dart`: `bodies without tiles make no tile reads`).

The end month for the three period-bound reads comes from `trendsTilesEndMonth`. In Month by month it
is the selected month, including a future one. In Year by year it is December of the selected year,
clamped to the current month when that December is later. Category movers calls
`AnalysisQueries.readCategoryMovers()` with no period and therefore never follows the selected
period; Fixed vs flexible, Savings rate and Day-of-week pattern call `readFixedVsFlexible`,
`readSavingsRate` and `readDayOfWeekPattern` with the end month, so they change when the slot or page
changes and are identical under both kinds (`trends_tiles_projection.dart:trendsTilesEndMonth`,
`app/lib/ledger/analysis_queries.dart:readCategoryMovers`, `readFixedVsFlexible`,
`readSavingsRate`, `readDayOfWeekPattern`).

Each tile resolves independently through `sectionStateOf`, whose `isValid` parameter fails a current value that answered the wrong window. A failed read gives `SectionFailed`. A result that is
not ready, or whose source revision differs from the Ledger revision, gives `SectionLoading`. A
ready read whose `endMonth` differs from the requested month, or a Savings rate read without twelve
months, also gives `SectionFailed`. The Day-of-week pattern result has no `endMonth`, so its guard
is the window: it must equal the twelve months ending at the requested month (`_twelveMonthWindow`),
and any other window gives `SectionFailed`. A failed tile therefore never replaces the rest of the
ready body. Each card shows a `LoadingSkeleton` while pending, a `LoadErrorView.box` with Retry while
failed, and its content when ready. Retry from any failed tile calls `TrendsViewModel.retry`, which
calls `AnalysisQueries.retry()` (`trends_view_model.dart:TrendsNotifier.retry`,
`trends_category_movers_card.dart`, `trends_fixed_vs_flexible_card.dart`,
`trends_savings_rate_card.dart`, `trends_tiles_projection_test.dart`: `read failure stays inside the tile`,
`tile guards`).

The tiles are display-only: the cards have no tap handler, selection or navigation, and only Retry
on a failed tile is interactive. The mappers format everything before the cards draw it:

- Category movers (`mapCategoryMovers`) shows the matched-day changes in read order without a cap.
  Each row has the category name, an up or down direction (expense tone for higher, income tone for
  lower), a caption with the observed total against the usual mean and the observed range, the signed
  difference and an optional signed percent. A `historyNeeded` read gives the history message with no
  rows; an available read with no changes keeps the range and gives the no-change message. The
  qualifier names the baseline months (`trends_movers_mapping.dart`).
- Fixed vs flexible (`mapFixedVsFlexible`) splits spending into Planned recurring and Everyday
  spending with one-decimal shares and amounts, and flex values in tenths of a percent that sum to
  1000. A zero total or missing planned share gives the empty message. The aside joins the window
  start month and the end month (`trends_fixed_mapping.dart`).
- Savings rate (`mapSavingsRate`) shows the period average as a one-decimal percent with the
  complete-month count (Unavailable without an average) and twelve monthly bars, with the last
  month selected. Bar values clamp to 0 through 100. A bar is blank for a pre-record or future
  month, or an incomplete month without a rate; a gap for a complete month without a rate; incomplete
  for an incomplete month with a rate; and a value otherwise. When no month has a rate the empty
  message shows. The qualifier lists incomplete, no-records and no-income
  months (`trends_savings_mapping.dart`). The card passes `marksIncomplete: true` to `MonthBarChart`,
  so `MonthBars` draws an incomplete bar in `colors.incomplete` instead of `colors.action`; every
  other `MonthBarChart` keeps the default `false` and draws no such mark
  (`trends_savings_rate_card.dart:_SavingsChart`,
  `app/lib/ui/common/charts/month_bar_chart.dart`, `month_bars.dart`).
- Day-of-week pattern (`mapDayOfWeekPattern`) shows the 12-month window as its aside (for example
  "Nov 2025 - Oct 2026") and seven weekday bars, Monday first, labelled M T W T F S S. The highest
  weekday's bar takes the selected-mark fill, and its peak headline reads "<Weekday> is highest", with
  "Average per <Weekday>" and the signed expense amount beneath. A null weekday average gives a blank
  bar with value 0 and the "no records" label. A net refund (a negative average, since an expense is a positive amount) clamps its bar to 0
  and reads signed `+`, while spending reads `-S$...`. The qualifier is fixed text. When no weekday
  has an average above zero, the empty message "No spending recorded in this period." replaces the
  bars and the peak, keeping the aside and the qualifier. The card passes no `onSelect`, so the bars
  take no taps (`trends_day_of_week_mapping.dart`, `trends_day_of_week_card.dart`).

## Navigation

`TransactionsFlow` handles `HistoryTrendsRequested`, seeds no month from History, and pushes one route containing `TrendsFlow(onEnded: ...)`.
`TrendsFlow` uses its nested navigator and renders `TrendsScreen`. The optional icon-only
`PageHeader` back control delegates to `FlowBase.goBack`; at the root this ends the Flow and pops the History-owned
route. System Back and the iOS edge swipe pop the enclosing route. `TransactionsFlow` holds its
single-route guard until the matching route's `completed` future (`transactions-ui.md`,
`app/lib/ui/transactions/transactions_flow.dart`, `app/lib/ui/common/base/flow_base.dart`).

A row or chart block calls `TrendsViewModel.requestCategoryDetail(rowIndex)`. Its named `source`
parameter defaults to `TrendsCategoryDetailSource.selectedPeriod`, resolving against
`body.breakdown.rows`; `wholePeriod` resolves against `body.wholePeriod.breakdown.rows`. The scoped
presentation supplies the source for the shared breakdown; Category averages always uses
`selectedPeriod`.
The notifier ignores the
request after disposal, outside a ready body, for an invalid index and for a row without a navigation
target, then emits `TrendsCategoryDetailRequested` carrying the unchanged `CategoryDetailArgs`:
`mainID` is the row's `mainBucketID`, `kind` the selected kind, `isYearRange` follows the mode and
`initialDate` is the effective selected UTC period. Null (Uncategorized) and synthetic transfer buckets
have no target and are inert; an unresolved non-null bucket ID stays navigable and displays as
Uncategorized. The notifier emits the step on its `StepChannel`, so clock, preference, query and
Ledger rebuilds neither emit nor re-deliver it. `TrendsFlow` listens with `listenToSteps`, drops a step
emitted while it does not listen, and pushes
`CategoryDetailScreen` on its own nested navigator. It holds a single-route
guard until that route's `completed` future, so repeated taps and taps during the reverse transition
open no second route. Returning performs no intent update or invalidation.
(`app/lib/ui/stats/trends_flow.dart`, `trends/trends_view_model.dart`,
`app/test/ui/stats/trends_navigation_state_test.dart`).

Category Detail preserves the incoming `CategoryDetailArgs` unchanged. Projection normalizes its
date for the page subtitle, totals and primary entries; switching trend mode or selecting a trend
period never moves that incoming page period.

Budgets live in the Money Budgets segment. Trends does not mount `BudgetsFlow`
(`app/lib/ui/money/money_flow.dart`).

## Screens and flows

- **Trends** - a `PageHeader` titled "Trends" (no app bar) with an optional back control, the kind and mode
  controls (always mounted), and a body that is skeleton trays, an error box (the shared `LoadErrorView.box`) with a filled Retry, the
  fresh-ledger empty state with interactive month controls or a disabled year period row, or the
  layout-specific ready composition described above
  (`app/lib/ui/stats/trends_screen.dart`, `app/lib/ui/common/navigation/page_header.dart`, `app/test/ui/stats/trends_layout_test.dart`).
- **Category Detail** - one pushed `CategoryDetailScreen` shows a `PageHeader` carrying the icon-only back control, category
  title and immutable incoming month/year subtitle, then kind-token 26 px headline, scope chips, optional
  Subcategories tray, and trend tray. `CategoryDetailArgs` retains its fields and value
  equality; the projection normalizes `initialDate` to UTC month/year start without changing the args
  (`category_detail_args.dart:CategoryDetailArgs`,
  `category_detail_projection.dart:categoryDetailUnreadyState`).
  Chips appear when children exist and offer All, every child, and Direct. Subcategories appears only
  for All with children, drawn as shared `BreakdownRow`s (`category_detail_sections.dart`); a failed read shows `LoadErrorView.box`. It includes zero-total children with a one-decimal parent-total share; the
  Direct breakdown row appears only for a positive direct total. Rows rank by descending total, name,
  then ID. The page headline uses `context.text.headline` and the expense or income `AmountStyle`;
  category color and icon do not style that amount (`category_detail_sections.dart:CategoryDetailHeadline`,
  `category_detail_body_mapping.dart:_chips`, `_directRow`, `_share`).
  The trend tray always presents the effective selected period's signed amount and entries on initial
  load and after mode changes. Its entries use a flat lazy list, newest first, with short
  date/category/account captions and no day headers. Tapping an entry opens Edit entry through `EntryRow`. An empty selected period displays
  `No entries in this period`
  (`category_detail_screen.dart:_CategoryDetailReadyView`,
  `flat_entry_sliver.dart:FlatEntrySliver`, `category_detail_trend.dart:_selectionSlivers`).
  The trend reuses `TrendsChart` (a thin wrapper over the shared `MonthBarChart`), shared mode controls and period row inside one `SliverTray`.
  Month mode uses the shared January-through-December grid and runtime bounds, including an empty
  scope; year mode contains three calendar years bounded by the first analysis-included record in
  the effective scope and the current year. Scope changes preserve the requested month basis.
  Clamps are derived for display and do not rewrite the requested intent. The chart mark, amount and
  entries follow the effective selected period on initial load, mode changes, paging and slot selection. Selecting any valid slot
  opens its signed total and entries, including a zero-total slot; the incoming page period remains
  fixed (`category_detail_intent.dart:CategoryDetailIntent`,
  `category_detail_trend_mapping.dart:mapCategoryDetailTrend`,
  `category_detail_trend.dart:CategoryDetailTrend`).

## Gotchas and invariants

- Analysis-driven totals can differ from Transactions for the same month because analysis also
  applies category inclusion gates. Both totals respect entry-level `includeInAnalysis` and count
  treat-as-expense transfers (`classify`, `Accounting.totals`,
  `app/test/ui/transactions_stats_totals_parity_test.dart`).
- The domain classifies treat-as-expense transfers into synthetic account-type buckets; retained
  slice helpers label those buckets and keep them non-navigable (`classify`,
  `app/lib/ui/stats/helpers/slices.dart:Slice.isNavigable`).
- Slice fractions guard zero totals.
- A trend period with zero total draws no bar, while its axis label remains selectable. An empty
  effective selected period still shows its signed zero headline and the empty-entry message.
- Category Detail scope and trend intent are route-local and independent of `trendsIntentProvider`.
  `TrendsFlow` pushes one typed `CategoryDetailRoute` through `pushAppRoute`, passes its `goBack` action to the detail screen, and
  holds its duplicate-route guard until that route completes. The detail provider and intent are
  auto-dispose families keyed by the incoming args (`app/lib/ui/stats/trends_flow.dart:_openCategoryDetail`,
  `category_detail_view_model.dart:categoryDetailIntentProvider`,
  `app/test/ui/stats/category_detail/category_detail_lifecycle_test.dart`).
- The former `SubcategoryTable`, category `TrendCard`, and `TrendLineChart` are removed. Keep
  `app/lib/ui/stats/helpers/trend.dart`: `budget_detail_view_model.dart` still calls `trendMonths`.
- `packages/analysis/lib/trends/trends_calendar.dart`: the supported years are the complete calendar years inside `DateTime`'s range of -271821 through 275760.
- `packages/analysis/lib/summaries/trends_page.dart` and `category_detail_page.dart` carry domain values only. The trend's bounds come from the first record in the effective scope, and the incoming period never moves with the trend.

## Requirements

- Category Detail reads only through the shared `AnalysisQueries`; its one composite result must match the
  current Ledger revision, and the spread evaluation day must match `todayProvider` before financial
  content appears (`CategoryDetailNotifier.build`, `projectCategoryDetailPage`).
- Slices roll categories up to main buckets, preserve synthetic transfer buckets, and sort by
  amount descending (`rollUp`, `app/lib/ui/stats/helpers/slices.dart:slices`).
- The Trends tiles are covered by logic tests of the mappers and the projection:
  `app/test/ui/stats/trends_movers_mapping_test.dart`, `trends_fixed_mapping_test.dart`,
  `trends_savings_mapping_test.dart`, `trends_day_of_week_mapping_test.dart` and
  `trends_tiles_projection_test.dart` (end month by mode, independent per-tile failure, revision,
  end-month and window guards, period following). No widget test
  covers the tile cards.
- Category Detail's scope, breakdown ordering/shares, mode-relative incoming mark, selected empty
  period projection, lifecycle, and replacement-cache behavior have focused tests
  (`app/test/ui/stats/category_detail/`,
  `app/test/boot/category_detail_cache_retry_test.dart`).
