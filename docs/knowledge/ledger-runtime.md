# Ledger Runtime

Last reconciled: 2027-01-01

## Feature overview

The app-layer runtime that wraps the domain: `Ledger` (the sole mutation hub), `EventBus`
(synchronous broadcast of `LedgerChange` batches), `AnalysisCache` (a source-revision-stamped cache of analysis
items), `AnalysisQueries` (the shared read engine), `PersistenceProcessor`
(the pipe from bus to store), the boot phase machine, the save state
and its Overview notice, and first-launch seeding. These live in `app/lib/ledger/` and `app/lib/boot/`.

The queries, summaries and result types the engine evaluates live in `packages/analysis`, a pure Dart
package that depends on `domain` and `meta` and never on Flutter, so they run unchanged in the
`AnalysisCache` isolate and cannot import `ui/`. The package has its own tests and a 100 percent
line coverage gate; engine behavior (states, memoization, retention, cache generations) stays tested
in the app. `analysis_compute.dart` stays in the app: it only wraps `analysisItems` in
`Isolate.run`.

## Key files

- `app/lib/ledger/ledger.dart` - the only object permitted to touch `LedgerState`; every local
  mutation forwards to a domain mutator through `mutate`. `Ledger.state` returns the read-only
  `LedgerView` base class (`packages/domain/lib/src/ledger_state/ledger_state.dart`: the six maps plus
  the query extensions), so a consumer cannot mutate state around the commit path. Code that builds or
  restores a ledger (importer, seed, persistence, tests) still uses `LedgerState`.
  `LedgerCommands` implements the domain command interfaces `EntryCommands`, `AccountCommands`,
  `CategoryCommands`, `PlanCommands` and `BudgetCommands`
  (`packages/domain/lib/src/commands/ledger_commands.dart`); view models call them through
  `entryCommandsProvider` and its siblings in `app/lib/boot/command_providers.dart`, so a test overrides one
  provider with a small fake instead of seeding a ledger. `Ledger` has no mutators of its own: all of them live once in
  `LedgerCommands` (`ledger.commands`), and the providers hand out that object, not the `Ledger`. `Ledger`
  implements `LedgerReads` (`app/lib/boot/ledger_reads.dart`: `state`, `revision`, `categories` and
  `Listenable`), which is all the UI reads. `Ledger.state` is a `LedgerView.of` view that is not a
  `LedgerState`, so no caller can downcast to the mutable state. `addPlanAndResolve` and
  `updatePlanAndResolve` save a plan and resolve it in one commit inside `LedgerState.transaction`, which restores the earlier contents if resolution throws. `LedgerView.snapshot()` is the one copy of the six tables (analysis refresh and the Money Manager import rollback use it).
- `app/lib/ledger/event_bus.dart` - one `StreamController<List<LedgerChange>>.broadcast(sync: true)`;
  `publish(List<LedgerChange>)` and `subscribe()` returning `Stream<List<LedgerChange>>`.
- `app/lib/ledger/analysis_cache.dart` - cache of `analysisItems`, refreshed by
  `AnalysisQueries` with the ledger revision as its source revision (`refresh(state, sourceRevision:)`).
  It does not listen to the bus and keeps no revision of its own. It exposes a publication counter, the
  accepted source revision, `isRefreshing(sourceRevision)` and the last failure, and notifies on each
  accepted result and each newest failure.
- `app/lib/ledger/ledger_session.dart` - pairs a ready Ledger with its non-null analysis cache.
- `app/lib/ledger/analysis_queries.dart` - `AnalysisQueries`, the observable query service
  that implements `AnalysisReads`: ledger listener, refresh owner and memo engine. Its one read entry point is `read<T>(AnalysisQuery<T>)`, which picks the memo key
  and the evaluation input from the query's base class.
- `packages/analysis/lib/analysis_query.dart` - `AnalysisQuery<T>`, the sealed, value-equal query type,
  and its three base classes. `LedgerQuery` evaluates from the ledger view and keys on the Ledger
  revision. `DatedLedgerQuery` evaluates from the ledger view and today and keys on revision and today.
  `ItemsQuery` evaluates from an `ItemsInput` (ledger view, cached analysis items, today, insight rules),
  is gated on cache readiness and keys on revision and today. `evaluate` is pure, so a test calls it with
  a ledger view and items, with no engine, cache or clock.
- `packages/analysis/lib/queries/` - one file and one class per read, such as `PeriodQuery` and
  `RecentQuery`. A query normalizes its windows (`startOfDayUtc`), month and year anchors, IDs and source
  scope (`normalizedScope`) in its constructor and lists the canonical values in `props`, so equality is
  the cache identity. Adding a read is one new query class.
- `packages/analysis/lib/analysis_reads.dart` - `AnalysisReads`, the read contract: `read<T>` and
  `retry`. `projectTrends` and the Trends tile projection depend on it, and a test fake overrides `read`
  once.
- `app/lib/ledger/query_memo.dart` - `QueryMemo`, the Flutter-free memo behind `AnalysisQueries`: one
  per-identity LRU of results, one failure map, and one evaluation path for ledger-only and cache-gated
  reads (`app/test/ledger/query_memo_test.dart`). Its identity and key are any value-equal objects; the
  engine uses the query as identity and a record of the query, revision and, where relevant, today as key.
  `AnalysisQueryResult.isCurrentAt` and `valueIfCurrentAt` replace hand-written `sourceRevision`
  comparisons in view models.
- `packages/analysis/lib/` - package-owned query result types and pure helpers for summaries,
  entry metadata, register days, recent entries, upcoming items, weeks, search, calendar days,
  period completeness, month and year spreads, category breakdowns, scoped trends,
  monthly and yearly Trends periods, and compared with usual. `summaries/trends_period.dart` owns
  the sealed `TrendsPeriod` variants and their category-average result types.
  The pure card query lives in `packages/analysis/lib/read_models/card_statement.dart`.
- `packages/analysis/lib/summaries/payable_cards.dart` - `PayableCard` and `payableCards`, the pure
  helper behind `readPayableCards`: the active card accounts with a statement day and a Payable above
  zero, each paired with its domain `CardStatement` and days to the cut, ordered by next cut, then
  account name, then account ID.
- `packages/analysis/lib/percent_shares.dart` - `largestRemainderSharePercents`, the exact-Decimal
  largest-remainder allocation of 1000 tenths. It sums the amounts itself and throws
  `InvalidAnalysisInput` for a negative amount or a zero sum. `categoryBreakdown` and `byAccount`
  both call it, so a change to it changes both reads together. Its Lean model and theorems are in
  `proofs/`; see `proofs/README.md`.
- `packages/analysis/lib/summaries/biggest_entries.dart` - `biggestEntries`, the largest expense
  entries of a window.
- `packages/analysis/lib/summaries/by_account.dart` - `byAccount`, spending and income per account
  with each account's share of spending.
- `packages/analysis/lib/summaries/day_of_week_pattern.dart` - `dayOfWeekPattern`, the average
  expense per weekday over a window.
- `packages/analysis/lib/insights/usual_baseline.dart` - the usual baseline shared by month pace
  and budget forecasts: the complete months before the current month, the three-month minimum, and cents
  rounding.
- `packages/analysis/lib/summaries/month_pace.dart` - `monthPace`, the current month's cumulative
  spend through today and the usual pace comparison.
- `packages/analysis/lib/budgets/budget_forecast.dart` - `budgetForecasts`, the month-end projection
  per budget and the over-pace count, using the same usual baseline.
- `app/lib/boot/ledger_backed_notifier.dart` - the mixin that gives ViewModels the ready
  `LedgerReads` and `AnalysisReads` (`ui-framework-mvvm.md`).
- `app/lib/persistence/store/persistence_processor.dart` - subscribes to the bus and forwards each
  batch of changes to `store.enqueue`.
- `app/lib/boot/app_boot.dart`, `app_phase.dart`, `app_boot_provider.dart`, `seed_data.dart` - boot
  state machine, its Riverpod notifier, and the sample dataset.
- `app/lib/boot/app_bindings.dart`, `ledger_runtime.dart`, `analysis_runtime.dart`,
  `persistence_providers.dart` - the runtime side of the providers (see Provider layer).
- `app/lib/boot/clock_providers.dart` - `clockProvider` and `todayProvider`. `app/lib` reads the wall
  clock only there (rule DATE-5 in `tool/date_rules.dart`), so every screen takes today from
  `todayProvider` or a parameter; the day rollover ticker lives in
  `app/lib/ui/shell/day_ticker.dart`, and the month override in
  `app/lib/ui/budgets/budget_list/budgets_month.dart`.
- `app/lib/boot/save_state.dart` - `SaveStateNotifier`, which holds the latest `SaveBannerState`
  (defined in `boot/save_banner_state.dart`) and is
  exposed as `saveStateProvider` in the same file. Overview's notice composition is its only reader
  (`overview-ui.md`).

## Module interactions

`Ledger._mutate` throws `LedgerLocked` while `runExclusive` holds the ledger (see
`money-manager-import.md`, "Ledger lock"). Otherwise it runs, in order: the domain mutator (throws `LedgerError` on rejection), the debug
invariant sweep, then `_commit`: for a non-empty batch it increments `Ledger.revision`,
publishes one atomic batch, and notifies listeners (`ledger.dart`). `revision` starts at zero and
counts committed batches rather than individual changes. Empty commits
leave the revision unchanged and publish and notify nothing
(`app/test/ledger/ledger_revision_test.dart`).
A cascade such as `addPocket` publishes the pocket upsert and the updated parent
account as one batch. A throwing mutator publishes nothing. An empty change list publishes
nothing (`event_bus.dart:publish`). Delivered batches are unmodifiable lists under the existing
debug-only assert discipline, so a subscriber cannot mutate a batch in flight
(`persistence_processor.dart:_forward`).

The bus feeds `PersistenceProcessor` only. Analysis follows the Ledger through its `ChangeNotifier`:
`AnalysisQueries` listens to the Ledger and asks the cache to refresh at `Ledger.revision`, so the
first refresh includes commits made before the session was acquired. UI reacts through Ledger,
queries and cache listeners. `PersistenceProcessor.start` attaches during boot before the Ledger
reaches the UI (`app/lib/boot/app_boot.dart`, `app/lib/ledger/analysis_queries.dart`).

`ledgerSessionProvider` (`app/lib/boot/analysis_runtime.dart`) is a `Provider<LedgerSession?>` that
watches `ledgerProvider` and returns null while the Ledger is unavailable. A ready session pairs that
Ledger with a non-null `AnalysisCache`, which needs no start step. The provider owns the cache and
registers `ref.onDispose(cache.dispose)`; a replacement Ledger rebuilds the session and disposes
the outgoing cache. Boot does not acquire or start the cache (`app/lib/ledger/ledger_session.dart`;
provider identity and retry coverage in `app/test/boot/ledger_session_provider_test.dart`).
`analysisComputeRunnerProvider` supplies the watched `AnalysisRunner`, defaults to
`isolateComputeRunner` (which runs through `runInIsolate` in `app/lib/boot/compute_runner.dart`, the
only `Isolate.run` seam), and supports a `syncComputeRunner` override while preserving session
lifecycle wiring (`app/lib/boot/analysis_runtime.dart`,
`app/test/boot/ledger_session_provider_test.dart`).

`LedgerBackedNotifier` reads `ledgerReadsProvider` and `analysisQueriesProvider` and throws
`LedgerNotReady` when the one asked for is null; it exposes no session or cache
(`app/lib/boot/ledger_backed_notifier.dart`). Each ViewModel watches the providers it rebuilds on.
View models that read analysis watch
`analysisQueriesProvider` and rebuild when it notifies, so `CategoryDetailNotifier`,
`BudgetsListNotifier`, `BudgetDetailNotifier` and `OverviewNotifier` hold no cache or listener of
their own, and a session replacement rebuilds them through the watched dependency. View models that
compute from `LedgerState` alone (Accounts, Category list, Plan list, Recycle bin and History) are
`autoDispose`, build synchronously, attach a Ledger listener in `build` and remove it in
`onDispose` (`app/lib/ui/stats/category_detail/category_detail_view_model.dart`,
`app/lib/ui/budgets/budget_list/budgets_list_view_model.dart`,
`app/lib/ui/budgets/budget_detail/budget_detail_view_model.dart`,
`app/lib/ui/overview/overview_view_model.dart`, `app/lib/ui/accounts/accounts_view_model.dart`).

## Provider layer

The providers UI code reads are declared in `app/lib/boot/` over interfaces, in files that reach no
Drift, `persistence/`, `import/` or `ledger/` code:

| File | Providers | Type |
| --- | --- | --- |
| `app_phase.dart` | `appPhaseProvider` | `AppPhase` |
| `boot_controls.dart` | `bootControlsProvider` | `BootControls` |
| `ledger_providers.dart` | `ledgerReadsProvider` | `LedgerReads?` |
| `command_providers.dart` | `entryCommandsProvider` and its siblings | the domain command interfaces |
| `analysis_providers.dart` | `analysisQueriesProvider` | `AnalysisReads?` |
| `import_providers.dart` | `moneyManagerImporterProvider`, `importFilePickerProvider` | `MoneyManagerImport?`, `ImportFilePicker` |

Each throws `ProviderNotBound` (`provider_not_bound.dart`) until `appBindings()`
(`app_bindings.dart`) binds it. `main.dart` and the integration flows
(`app/integration_test/support/flow_app.dart`) pass that same list, so there is one place that joins
interfaces to implementations (`app/test/boot/app_bindings_test.dart`).

The runtime sits in `app_boot.dart`, `app_boot_provider.dart`, `ledger_runtime.dart`,
`analysis_runtime.dart`, `persistence_providers.dart` and `app_bindings.dart`, which UI files do not
import, directly or through another file. Three rules enforce this (`docs/BANNED.md`): BOUND-1 bans
a UI import from `ledger/`, `settings/` or `import/` (the pure preference value files in `settings/`
excepted),
BOUND-22 bans a `boot/` import of `ui/`, and BOUND-23 bans any import chain from a UI file that
reaches Drift, `persistence/`, `import/` or `ledger/`.

`ledgerProvider` is declared in `ledger_runtime.dart` and bound in `app_bindings.dart` from
`LedgerReady`. `ledgerReadsProvider` and the command providers follow the `Ledger` identity, so a
retry that builds a new Ledger rebuilds their readers. The binding stays out of
`ledger_runtime.dart` because it needs `appBootProvider`, which reaches persistence, and the test
helper imports `ledger_runtime.dart`.

`analysisQueriesProvider` is a `NotifierProvider` over `AnalysisReadsNotifier`, whose
`updateShouldNotify` returns true. `AnalysisQueriesNotifier` publishes the same `AnalysisQueries`
instance on every change, so a plain forwarding `Provider` would compare the value equal and drop the
update (`app_bindings_test.dart`, 'a ledger change reaches an analysis listener').

Tests bind what they read with `ledgerOverrides` and `ledgerOverridesFrom`
(`app/test/support/ledger_overrides.dart`), which also bind `ledgerReadsProvider` and every command
provider, and with `analysisBindings` (`app/lib/boot/analysis_runtime.dart`) for analysis. Tests of
the real boot chain use `bootContainer` (`app/test/support/boot_ready.dart`). Riverpod asserts when
one container overrides a provider twice, so a test that fakes one of those overrides it without
these helpers. A widget test can pass while a binding is missing, because the view turns
`ProviderNotBound` into its error state, so bind every provider the view reads.

`refresh(state, sourceRevision: ...)` takes the source revision from its caller; the cache keeps no
revision counter of its own and does not listen to the bus. It captures all six LedgerState tables,
including `binnedEntries`, with `LedgerView.snapshot()` before running `analysisItems` through `isolateComputeRunner`; `syncComputeRunner` is an injectable
test seam (`app/lib/ledger/analysis_cache.dart:refresh`, `isolateComputeRunner`,
`syncComputeRunner`). Requests for the same pending source revision share one Future, and a request
for the accepted source revision does no work. A completion replaces `items` only when its source
revision exceeds `itemsSourceRevision`; acceptance stores an unmodifiable item list, stamps the
source revision, increments `itemsRevision`, and notifies once. Older work may be accepted while
newer work remains pending, but cannot overwrite a newer accepted result
(`analysis_cache.dart:_run`; `app/test/ledger/analysis_cache_source_revision_test.dart`).

A failed computation preserves accepted items and records `lastFailure` as an
`AnalysisCacheFailure` containing the error, stack trace, and source revision. It notifies listeners
once when it records the failure and permits retry at the same revision. Failures at or below the
accepted source revision are inert and notify nothing; an older failure cannot replace a newer
retained failure and notifies nothing. `isRefreshing(sourceRevision)` is true while a compute for
that revision is pending. Acceptance clears
a failure at or below its revision (`analysis_cache.dart:_run`;
`app/test/ledger/analysis_queries_test.dart:olderFailureAfterNewerFailureKeepsTheNewerFailure`).
`dispose` synchronously disables late computation acceptance
(`analysis_cache.dart:dispose`; `app/test/ledger/analysis_cache_source_revision_test.dart`).

## Analysis queries

`AnalysisQueries` is the single shared read service, exposed by
`analysisQueriesProvider` and bound to one Ledger and its cache. Its pure helpers and result types
live under `packages/analysis/lib/`; `CardStatement` and `cardStatement` are domain-owned
(`packages/analysis/lib/read_models/card_statement.dart`). It requests refresh on
construction and every Ledger notification, independently of ViewModels. Failed evaluations are a
set of memo keys that each embed the query and the Ledger revision they failed at; every Ledger notification
clears the set (`_onLedgerChanged`), so it only ever holds keys of the current revision. `retry()` clears the failed
evaluations, requests refresh at the current revision, and notifies listeners once when it cleared a
memo failure or started new compute work. It does not notify when the cache is already current and
no failure was held (`AnalysisCache.refresh` returns a completed future without invoking the runner),
nor when a refresh for the revision is already in flight and no failure was held; a later Ledger notification also recovers from a cache failure. Reads and failed refreshes start no recursive work. Disposal removes
its Ledger/cache listeners and suppresses late notifications; cache ownership remains with the
session (`app/lib/ledger/analysis_queries.dart`; `app/test/ledger/analysis_queries_test.dart`).

`analysisQueriesProvider` is a nullable, non-autoDispose `NotifierProvider` (see Provider layer).
`AnalysisQueriesNotifier` watches `ledgerSessionProvider`. It returns null until a ready session
exists, creates queries from that session, publishes them on every notification, and owns their
disposal. Session replacement replaces queries with the new Ledger/cache pair. It reads
`todayProvider` initially and listens for changes through `setToday`, so day rollover updates the
existing query object without a cache computation
(`app/lib/boot/analysis_runtime.dart:AnalysisQueriesNotifier`;
`app/test/boot/analysis_queries_provider_test.dart`).

Every read is a query class passed to `read`; the names below such as `readPeriod(window:, sourceIDs:)`
stand for `read(PeriodQuery(window:, sourceIDs:))`, and `readX` for `XQuery`
(`app/test/ledger/analysis_query_test.dart`). The reads
`readToday()`, `readPeriod(window:, sourceIDs:)`, `readWeeks(window:, sourceIDs:)`,
`readCategoryBreakdown(period:, mode:, kind:, level:)`,
`readScopedTrend(period:, mode:, kind:, mainBucketID:, scope:)`, `readBudgets(month:)`, and
`readBudgetDetail(budgetID:, displayedYear:, selectedMonth:)` return
`AnalysisQueryResult<T>` with nullable `value`, `ready`/`loading`/`failed` state, nullable
`sourceRevision`, and an optional `failure` payload. A failed result carries the thrown evaluation error
or the cache's failure for the matching revision, keeps any prior value, and a successful retry returns
null again. `readBudgets` returns a `BudgetsOverview` and `readBudgetDetail` a `BudgetDetail`; both normalize
ids and dates before the memo identity is formed (see [budgets.md](budgets.md)). `readToday()`
returns a `TodaySummary` with `spent`, `dailyGuide` and `monthlyCap`;
the Overview consumes it (see [overview-ui.md](overview-ui.md)). These reads mix Ledger state with
analysis items and evaluate only when `cache.itemsSourceRevision == ledger.revision`. While
pending or failed, a previously read query retains its last successful value and that value's
revision, provided its identity is still retained (see the memo bound below); a query without a
successful value returns null for both. A calculation exception fails
only that query. The service notifies on every Ledger notification and day change, so reads that
do not wait for the cache update at once, and notifies again when the cache accepts the current
Ledger revision or that revision's refresh fails. Interim publications and older completions emit
no query notification
(`packages/analysis/lib/queries/mixed_query.dart:MixedQuery`, `_onLedgerChanged`, `_onCacheChanged`,
`_requestRefresh`;
`app/test/ledger/analysis_queries_test.dart`, `app/test/ledger/analysis_queries_memo_test.dart`).

Successful mixed results are memoized by query value, normalized today and Ledger revision, and are
evaluated only at the accepted cache source revision. A period query holds normalized window endpoints and
a normalized, deduplicated source-ID set; null scope and empty scope are distinct. A query with no
window equals no other query with an explicit window, so a default and an explicit window each hold their own
memo entry. A category-detail query keeps the scope it was given, so a stale subcategory scope and the
all-categories scope hold separate entries that evaluate to the same value. `setToday` normalizes
the calendar day, ignores same-day changes, and notifies on every day change. For mixed reads, a day
change during pending work retains the old value until coherent evaluation can resume.

Memoized results are bounded by `_maxRetainedIdentities` (256 identities). Each read moves its
identity to the most recent position (`_touch`), and storing a result evicts the least recently
read identities beyond the cap (`_retain`). An evicted identity loses its last successful value,
so a later pending or failed read of it returns no previous value
(`app/lib/ledger/analysis_queries.dart`; `app/test/ledger/analysis_queries_memo_test.dart`;
`app/test/ledger/analysis_queries_retention_test.dart`:
`readingMoreThanTheCapEvictsTheOldestIdentity`,
`aRecentlyReadIdentitySurvivesWhileTheOldestIsEvicted`,
`stalePreviousValueSurvivesALedgerChangeWithinTheCap`; retry notification in
`analysis_queries_test.dart`: `retryNotifiesListenersWhenItStartsNewWork`, `retryDoesNotNotifyWhenNothingChanges`).

`TodaySummary` contains the normalized day, that day's analysis-gated expense total, and an
optional daily guide. The guide uses the applicable unscoped budget's monthly limit, divided by
calendar days in the month and rounded half-up to whole dollars.
It is null without an applicable budget; multiple applicable unscoped budgets fail evaluation
(`packages/analysis/lib/summaries/today_summary.dart`; `packages/analysis/test/today_period_queries_test.dart`).

`PeriodSummary` contains the normalized requested `[start, end)` window, an effective window equal
to it, expense/income totals, `net = income - spent`, and absolute transfer volume `moved`. Totals
are committed amounts: every entry dated in the window counts, including entries dated after today,
so the current month's figure includes bills already logged for later days. Overview's This month
card consumes it for the current month. An empty window has zero totals; reversed endpoints fail
evaluation.
Without a source scope, totals use cached analysis items. A scope selects active entries touching
any selected source and classifies them against the complete Ledger source set; an empty scope
selects nothing. `moved` counts each qualifying active transfer once, regardless of analysis gates;
treat-as-expense transfers can contribute to both spending and moved volume
(`packages/analysis/lib/summaries/period_summary.dart`; `packages/analysis/test/today_period_queries_test.dart`).

`readRegisterDays`, `readRecent`, `readUpcoming`, `readSearch`, `readCalendarDays`,
`readCardStatement`, `readPayableCards`, `readFirstRecordMonth`, `readMonthCompleteness`, and `readWeekCompleteness`
evaluate against the current Ledger without waiting for analysis items.
Successful results carry `Ledger.revision`; memo keys include normalized query parameters and
revision, plus today for day-dependent reads. Exceptions fail only the affected query and retain
its previous successful value if it is still retained (`packages/analysis/lib/queries/ledger_only_query.dart:LedgerOnlyQuery`;
`app/test/ledger/analysis_service_test.dart`: `ledgerOnlyReadsComputeWhileMixedReadsStayPending`,
`equivalentReadsReuseAcrossNormalizedScopes`, `queryFailuresAreIsolatedAndRetryRecovers`).

- `readRegisterDays(window:, sourceIDs:, kind:)` returns newest-first populated days, with
  entries in reverse Ledger insertion order within each day. `registerDays` is the shared seam
  for History day groups and calendar selected-day totals. Its `Accounting.totals` semantics
  intentionally include excluded-category entries that analysis totals omit; entry-level
  `includeInAnalysis` still gates totals. Rows remain visible regardless of those flags
  (`packages/analysis/lib/summaries/register.dart`: `registerDays`, `registerTotals`;
  `packages/analysis/test/ledger_view_queries_test.dart`: `registerPreservesDaySectionsAccounting`,
  `registerTotalsMatchPeriodFixtureAndHistoryEqualsSelectedDay`).
- `readRecent(limit: 4, sourceIDs:)` excludes dates after today and sorts by date descending,
  breaking ties by entry id descending, so archiving and restoring an entry keeps its place
  (`packages/analysis/test/ledger_view_queries_test.dart:recentKeepsSameDayOrderAfterArchiveAndRestore`). `readSearch(query:, window:, sourceIDs:, kind:)`
  searches trimmed, case-insensitive entry, category, parent-category, source, and destination
  names and returns newest-first month groups with register totals. `registerDays` and
  `searchEntries` build the complete source set once per read and pass it as `complete` to
  `registerDay`/`registerTotals` rather than rebuilding it per day or month (`packages/analysis/lib/summaries/register.dart`,
  `packages/analysis/lib/search.dart`; `packages/analysis/test/ledger_view_queries_test.dart`).
- `readUpcoming(window:, sourceIDs:)` defaults to `[today, today + 42 days)` and merges future
  recorded entries, projected plan occurrences, and the next card statement. Same-day ties sort
  statement, plan, entry, then by stable ID. `readCalendarDays(window:, sourceIDs:)` returns
  oldest-first populated days containing recorded entries and projected plans. Both use the same
  cursor-aware projection without mutating Ledger state. Upcoming statements filter by source
  scope before computing `cardStatement`, so out-of-scope cards cost no statement work; see
  [recurring-plans-and-accounting.md](recurring-plans-and-accounting.md)
  (`packages/analysis/lib/summaries/upcoming.dart`, `packages/analysis/lib/summaries/calendar.dart`; `packages/analysis/test/ledger_view_queries_test.dart`).
  History's Calendar view reads `readCalendarDays` for the selected month, and History search reads
  `readSearch` with the trimmed query and no window (all months); see
  [transactions-ui.md](transactions-ui.md). Plans appear in `readCalendarDays` only from today
  forward, so past months hold recorded entries alone.
- `readWeeks(window:, sourceIDs:)` returns Monday-based full weeks intersecting the requested
  window, including days outside its endpoints. Each effective window is the full week, and totals
  are committed: entries dated after today count, so future weeks can hold spending. A week that
  crosses a month boundary has the same range and amount when read through either month, so a
  month's week rows can add up to more than its period total. Spending and counts use expense
  analysis items; scoped reads classify touching active entries against all source IDs. Every
  scope uses the same cache-revision gate (`packages/analysis/lib/summaries/weeks.dart`, `packages/analysis/lib/queries/weeks_query.dart:WeeksQuery`;
  `packages/analysis/test/ledger_view_queries_test.dart`: `weeksTotalAcrossMonthBoundaryWithCounts`).
- `readFirstRecordMonth()` returns the domain `firstRecordMonth`
  (`packages/analysis/lib/read_models/first_record_month.dart`; defined in
  `recurring-plans-and-accounting.md`). `readMonthCompleteness(month:)` and `readWeekCompleteness(containingDay:)`
  normalize to the month or Monday-start week and classify it with `classifyPeriod`: preRecord
  before firstRecordMonth (always on an empty ledger), complete once the window ends on or before
  today, otherwise incomplete. Their memo keys include today, so day rollover reclassifies without
  runner work (`packages/analysis/lib/insights/completeness.dart`; `packages/analysis/test/completeness_queries_test.dart`).
- Completeness reads publish the current Ledger revision while `readWeeks` and `readPeriod` keep
  their previous value during a pending cache refresh. A consumer that combines them treats the
  pair as coherent only when both `sourceRevision` values are non-null and equal, and shows
  loading otherwise (`analysis_completeness_test.dart`:
  `deletingEarliestEntryDuringPendingRefreshSplitsCompletenessFromTotalsUntilAcceptance`).
- `readMonthSpread(endMonth:, kind:)` is a mixed read returning twelve chronological month slots
  ending at `endMonth` for expense or income. Each slot holds only its month, window, committed
  whole-month total and item count; the current-month slot equals `readPeriod` for that month.
  Slots carry no display state: an empty month, before or after the first record, is a zero total
  with item count 0, and the spread has no qualifier text. Completeness is used only by usual and
  insight comparisons. `earliestSpreadEndMonth` bounds backward navigation in 12-month pages
  anchored at the current month. It is computed from firstRecordMonth inside the gated
  evaluation, so it and the totals share one revision. An end month after the current month fails
  the read.
  `MonthSpread` compares its slots element-wise (`packages/analysis/lib/summaries/month_spread.dart`;
  `packages/analysis/test/month_spread_queries_test.dart`).
- `readYearSpread(endYear:, kind:)` is a mixed read returning three chronological calendar-year
  slots ending at `endYear`. Each slot holds its year, `[1 January, next 1 January)` window,
  committed total and item count, including entries dated after today, with no matched-month
  filtering and no display state; an empty year is a zero total. `earliestSpreadEndYear` bounds
  backward navigation in 3-year pages anchored at the current year and is computed from
  firstRecordMonth inside the gated evaluation. An end year after the current year fails the read
  (`packages/analysis/lib/summaries/year_spread.dart`; `packages/analysis/test/year_spread_queries_test.dart`).
- `readTrendsPeriod(endPeriod:, mode:, kind:, level:)` is a mixed read returning the sealed
  `TrendsPeriod`: `MonthTrendsPeriod` for month mode and `YearTrendsPeriod` for year mode. Its query
  identity uses a normalized UTC month-start or January 1 year anchor, plus mode, category kind, and
  breakdown level. Month mode accepts past, current, and future endpoints and combines a rolling
  12-slot month spread ending at that endpoint with a category breakdown over its whole 12-month
  window. A December endpoint yields January through December; totals include committed future
  entries within the window. Year mode never places an end after the current year (the trend grid bounds it) and combines the
  three-calendar-year spread with a category breakdown over its whole three-year window. `largestRow`
  is the first ranked row or null; `highestMonth` or `highestYear` is the highest-total complete
  period with a positive total, or null. `CategoryPeriodAverages.completePeriodCount` counts complete
  month windows in month mode and D8-complete calendar years in year mode; a year beginning before
  `firstRecordMonth` is excluded in full. Each average row has a null mean when no periods are
  complete. The Trends page reads it through `TrendsPageQuery`, an `ItemsQuery`, so it gets revision gating and retry
  (`packages/analysis/lib/queries/trends_page_query.dart:TrendsPageQuery`,
  `packages/analysis/lib/summaries/trends_period.dart:trendsPeriod`, `yearTrendsPeriod`;
  `packages/analysis/test/trends_period_test.dart`: `a December aggregate includes committed future
  entries`).
- `readCategoryBreakdown(period:, mode:, kind:, level:)` is a mixed read returning
  `AnalysisQueryResult<PeriodBreakdown>` as an `ItemsQuery`, using the pure `categoryBreakdown`
  helper to group `AnalysisItem`s of one kind within one window into ranked `BreakdownRow`s.
  It normalizes `period` with `startOfDayUtc`; month mode covers its calendar month and year mode
  covers `[1 January, next 1 January)`. Both use committed amounts without clipping to today,
  so entries dated after today count. A future period is accepted and yields an empty breakdown
  unless entries are dated there. Row totals equal the matching expense or income total from
  `readPeriod` for that window and the matching month or year spread slot when available.
  Query identity includes mode, window start, kind and level; revision gating, retained values
  and retry follow the shared mixed-read pattern
  (`packages/analysis/lib/queries/category_breakdown_query.dart:CategoryBreakdownQuery`;
  `packages/analysis/test/category_breakdown_query_test.dart`:
  `mayBreakdownMatchesPeriodAndMonthSlotAtBothLevels`,
  `yearBreakdownCoversCalendarYearAndCountsFutureDecember`, `periodInputsNormaliseToUtcMidnight`,
  `memoIdentitySeparatesByKindLevelModeAndPeriod`, `breakdownFollowsMixedMemoAndRevisionGate`,
  `failedRefreshRetainsBreakdownAndRetryRecovers`, `futurePeriodsAreReadyAndEmptyUnlessBooked`).
  `BreakdownLevel.categories` uses `rollUp`; `subcategories` keeps leaf rows and marks
  a main's directly booked items as an `isDirect` 'Direct to <Main>' row when any child exists in
  `state.categories`, regardless of that child's lifecycle or `includeInAnalysis` flag. A childless
  main remains an ordinary row, as do synthetic transfer, uncategorized and unresolved buckets.
  Only positive-amount rows remain, ranked by amount descending, then normalized `bucketID` with
  null last, then non-direct before direct. `total` sums the items filtered by kind and window;
  each row carries a Decimal `sharePercent` of the whole period total, not its parent total,
  to 1 decimal place. Exact-Decimal largest-remainder allocation distributes 1000 tenths so
  a nonempty breakdown's shares sum to exactly 100.0. Equal remainders break by the same bucket
  identity order used for ranking, independent of amount rank. A positive row can have a 0.0 share
  and remains present; an empty breakdown has no rows (`packages/analysis/lib/breakdowns/category_breakdown.dart`;
  `packages/analysis/test/category_breakdown_test.dart`).
- `readScopedTrend(period:, mode:, kind:, mainBucketID:, scope:)` is a mixed read returning
  `AnalysisQueryResult<ScopedTrend>` as an `ItemsQuery` around the pure `scopedTrend` helper.
  It normalizes `period` with `startOfDayUtc`; month mode anchors at the period's month start,
  and year mode anchors at December 1 of the period's year. Memo identity includes mode, anchor,
  kind, main (`bucket:<id>` or `uncategorized` for null), and scope (`all`, `direct`, or `sub:<id>`).
  Period, anchor, main ID, and subcategory ID are normalized before identity construction;
  `SubCategoryScope` normalizes its ID on construction. Revision gating, retained values, and
  retry follow the shared mixed-read pattern. A future month or year, or a subcategory scope that
  is not a child of the main, returns a failed result only for its own identity
  (`packages/analysis/lib/queries/scoped_trend_query.dart:ScopedTrendQuery`;
  `app/test/ledger/analysis_scoped_trend_query_test.dart`:
  `memoIdentitySharesEquivalentInputs`, `memoIdentitySeparatesByKindModePeriodMainAndScope`,
  `trendFollowsMixedMemoAndRevisionGate`, `failedRefreshRetainsTrendAndRetryRecovers`,
  `invalidTrendFailsOnlyItsIdentity`). The helper filters items for a nullable,
  normalized main bucket using `AnalysisCategoryScope`: `all` matches `mainBucketID`,
  `direct` matches the raw normalized bucket, and `subcategory` matches its raw normalized bucket
  after checking that it names a real child of the supplied main; invalid child/main pairs throw
  `ArgumentError`. Unknown, synthetic and null mains yield zero when unmatched. It computes no first record month
  (`scopedTrend` passes `firstRecordMonth: null`). It reuses pure
  `monthSpread` and returns a `ScopedTrend` with 12 chronological `MonthSlot`s of the requested kind.
  `AnalysisPeriodMode.month` covers the 12 months ending at the period's month; a future month
  throws `ArgumentError`. `year` covers January through December of the period's year, anchored
  at December; a future year throws `ArgumentError`. Year mode covers every entry dated in the
  selected calendar year as committed amounts, including entries dated after today; months with
  no entries are zero with itemCount 0. Scopes and results have value equality, including element-wise slots
  (`packages/analysis/lib/breakdowns/analysis_category_scope.dart`,
  `scoped_trend.dart`; `packages/analysis/test/scoped_trend_test.dart`:
  `month mode all scope sums children and direct`, `invalid child parent pairs throw`,
  `includes months after today in year mode`, `independent equal trends are equal`).
- `readComparedWithUsual(month:, kind:)` is a mixed read for a pace comparison. The observed
  total covers the selected month up to today for the current month, or the whole month for any
  other month, including committed future entries. The usual is the mean of the same elapsed days
  in exactly the three calendar months before it, each clipped to its own length; it is `available`
  only when all three months are complete
  under D8, otherwise `notEnoughData`, which screens show as 'Not enough data'. `baselineTotal` is
  exact and `usualMean` is its third at scale 12, so comparisons should use
  `observedTotal * 3` against `baselineTotal`. The headline figure stays the committed
  whole-month total. Future selections return a ready `notEnoughData` result with no baseline or
  mean. The pure `previousCompleteMonthWindows` helper is shared with insights and does not reject future
  selections (`packages/analysis/lib/breakdowns/compared_with_usual.dart`;
  `packages/analysis/test/compared_with_usual_queries_test.dart`: `futureSelectionReturnsReadyWithoutComparison`,
  `futureUsualIsUnavailableWithoutFailingOtherReads`).
- `readMatchedDayInsights()` and `readWeekSoFar()` are parameterless mixed reads at today with fixed
  `InsightRules` (optional constructor argument, not part of the memo key). Defaults: usual at least
  10, change at least 20, relative change at least 20%, at least 5 baseline expenses, at most 2
  category changes; every gate is inclusive and decided by exact cross-products on `3 * observed -
  baseline`, never on the rounded `usualMean`. Category changes compare day 1 to today with the same
  days of the three previous complete months (`previousCompleteMonthWindows`), roll expenses up to
  main categories, and count the 5 expenses per rolled-up category across its three baseline
  windows. They rank by absolute change, ties by bucket ID with null last. A missing baseline
  gives `historyNeeded` with no windows or changes; a complete baseline is `available` even with no
  changes. Week so far compares Monday to today with the same weekdays of the three preceding full
  weeks, each complete under D8 before clipping; a week without expenses counts as zero, and fewer
  than 5 aggregate baseline expenses gives `historyNeeded` with evidence kept and `qualifies`
  false. Results carry bucket IDs, windows and numbers only; `difference` and `usualMean` are
  thirds at scale 12 and `relativeChangePercent` is null for a zero baseline
  (`packages/analysis/lib/insights/insight_rules.dart`, `matched_day_insights.dart`, `week_so_far.dart`;
  `packages/analysis/test/insights_test.dart`, `packages/analysis/test/insights_queries_test.dart`).
- `readCategoryMovers()` is a parameterless mixed read that returns the
  same `MatchedDayInsights` shape as `readMatchedDayInsights()` with the same `InsightRules` gates,
  but its `changes` hold every qualifying category, rises and falls, sorted by absolute scaled
  change. `readMatchedDayInsights()` is the prefix of that list capped at
  `rules.maximumCategoryChanges`; both come from the public `categoryMovers` function
  (`packages/analysis/lib/insights/matched_day_insights.dart`). Trends is a consumer: the Category
  movers tile reads it with no period, through `projectTrendsTiles`
  (`app/lib/ui/stats/trends/trends_tiles_projection.dart`).
- `readSavingsRate({endMonth})` is a mixed read that returns a
  `SavingsRate`: 12 months ending at `endMonth` built from the income and expense `monthSpread`
  slots. Each month's rate is `100 * (income - spending) / income` at scale 12; a month with zero
  income has no rate and counts as a gap. `averageRatePercent` is the mean of the monthly rates over
  complete, non-gap months, and `averagedMonthCount` reports how many months it covers
  (`packages/analysis/lib/summaries/savings_rate.dart`).
- `readFixedVsFlexible({endMonth})` is a mixed read that returns
  a `FixedVsFlexible` for the 12-month window ending at `endMonth`. `total` is the expense total,
  `plannedRecurring` is the part made by plans (the expense entries recognised by
  `planGeneratedEntryIDs`, classified the same way as the total), and `everyday` is the total minus
  `plannedRecurring`. The two shares are rounded to one decimal and sum to 100.0; both are null when
  the total is zero (`packages/analysis/lib/summaries/fixed_vs_flexible.dart`;
  [recurring-plans-and-accounting.md](recurring-plans-and-accounting.md)).
- Trends consumes `readSavingsRate`, `readFixedVsFlexible` and `readDayOfWeekPattern` for its Savings
  rate, Fixed vs flexible and Day-of-week pattern tiles. The end month comes from `trendsTilesEndMonth`
  (`app/lib/ui/stats/trends/trends_tiles_projection.dart`): the selected month in Month by month, and
  December of the selected year clamped to the current month in Year by year. `_tiles` in
  `app/lib/ui/stats/trends/trends_projection.dart` requests all four tile reads only while building a
  ready body, and `projectTrendsTiles` maps each result to its own loading, failed or ready `SectionState`, so one
  tile failing leaves the other three unaffected.
- `readSavingsRate`, `readFixedVsFlexible` and `readDayOfWeekPattern` normalise `endMonth` to the first of
  its month, accept future endpoints, and are gated by the cache revision like every other mixed read
  (`packages/analysis/lib/queries/`).
- `readDayOfWeekPattern({endMonth})` is a mixed read that returns a
  `DayOfWeekPattern` for the 12 months ending at `endMonth`. The window starts on the first day of the month
  eleven months before the end month and ends at the end of the end month. Future endpoints are accepted:
  the window extends past today, the pure helper counts days only through today, and a window that starts
  after today has all-null averages. The read is an `ItemsQuery`, so its memo key holds today, the
  Ledger revision and the cache stamp, and a failed evaluation is recovered by `retry()` like the other
  mixed reads (`packages/analysis/lib/queries/day_of_week_pattern_query.dart:DayOfWeekPatternQuery`,
  `packages/analysis/lib/queries/day_of_week_pattern_query.dart:DayOfWeekPatternQuery`).
- `readMonthPace()` is a parameterless mixed read at today that returns a `MonthPace`. Its
  `cumulativeSpend` holds one entry per day from the first of the month through today, with zero
  days included, and its last entry equals `spentSoFar`. `spentSoFar` covers `[first of the month,
  today + 1 day)` and excludes committed entries dated after today. The usual pace uses the complete
  months among the 11 months before the current month, since the current month is never complete,
  counted from `firstRecordMonth`. When at least 3 are complete, `usual` holds `usualMonth` (the
  mean expense total of those months), `usualByToday` (the baseline total scaled to today's day of
  the month), `usualByMonthEnd` (equal to `usualMonth`) and `gap` (`spentSoFar` minus
  `usualByToday`, where a positive gap means spending is ahead of usual). Otherwise `usual` is null,
  and `completeMonthCount` reports how many months were complete. Each money figure is rounded once
  to cents, half away from zero, from exact decimal totals
  (`packages/analysis/lib/summaries/month_pace.dart:monthPace`,
  `packages/analysis/lib/insights/usual_baseline.dart`,
  `packages/analysis/lib/queries/month_pace_query.dart:MonthPaceQuery`).
- `readBudgetForecasts()` is a parameterless mixed read at today that returns a `BudgetForecasts`: the
  month-end projection per budget, with the All spending cap (unscoped budget or derived cap), and the
  over-pace count. It reads `firstRecordMonth` inside the gated
  evaluation, so the baseline and totals share one revision. Below the three-month minimum it returns
  no forecasts, with `completeMonthCount` reporting how many months were complete. The formula is in
  [budgets.md](budgets.md) (`packages/analysis/lib/budgets/budget_forecast.dart:budgetForecasts`,
  `packages/analysis/lib/queries/budget_forecasts_query.dart:BudgetForecastsQuery`).
- `biggestEntries(ledger:, window:)` returns the three largest expense entries of the window as
  `BiggestEntry` values holding the `EntryRecord` and a positive amount. Amounts are committed, so an
  in-window entry dated after today counts, and a treat-as-expense transfer counts as an expense.
  Income and plain transfers never appear. Order is amount descending, then date newest first, then
  entry ID descending; the list holds at most 3 entries
  (`packages/analysis/lib/summaries/biggest_entries.dart:biggestEntries`;
  `app/test/ledger/analysis_biggest_entries_test.dart`).
- `byAccount(ledger:, window:)` returns a `ByAccount` with one `AccountActivity` row per account. An
  expense is charged to the paying source account. Income is charged to the source account for an
  income entry and to the destination account for a transfer out of a flagged holder. A pocket rolls
  into its owning account, and a plain transfer appears in neither column. Rows are every active
  account plus every non-active account with activity in the window. Each row's
  `spendingSharePercent` is its share of `totalSpent` to 1 decimal place by
  `largestRemainderSharePercents`, with equal remainders going to the lower account ID, and it is
  null for every row when spending is zero. The mutators store every transfer with a positive
  amount, so a negative spent figure can only come from a stored row that bypassed them, and the
  read then throws `InvalidAnalysisInput` when total spending is above zero. Rows are ordered by
  account type code, then name, then ID. Row figures sum to the unscoped `periodSummary` totals, so
  they can differ from an account-scoped `readPeriod` read, which counts every entry that touches the account
  (`packages/analysis/lib/summaries/by_account.dart:byAccount`;
  `app/test/ledger/analysis_by_account_test.dart`,
  `packages/analysis/test/percent_shares_test.dart`,
  `packages/analysis/test/percent_shares_proof_cases_test.dart`).
- `dayOfWeekPattern(items:, ledger:, window:, today:)` returns a `DayOfWeekPattern` with seven
  `WeekdayAverage` entries from Monday to Sunday and the `highestWeekday`. The counted range is
  `[window.start, min(window.end, today + 1 day))`, so today is included and later days are not. A
  month contributes its days to that range when it holds at least one active entry of any kind, which
  is the same meaning as `firstRecordMonth`. The average for a weekday is the expense total on that
  weekday over the counted days, divided by the number of that weekday's counted days, rounded to
  cents half away from zero. A weekday with no counted days has a null average. `highestWeekday` is
  the weekday with the largest average, ties go to the earliest weekday, and it is null when no
  average is above zero
  (`packages/analysis/lib/summaries/day_of_week_pattern.dart:dayOfWeekPattern`;
  `packages/analysis/test/day_of_week_pattern_test.dart`).
- `readBiggestEntries({window})` and `readByAccount({window})` are ledger-only reads that wrap
  `biggestEntries` and `byAccount` over the Ledger state with no today. Both normalize the window
  endpoints with `startOfDayUtc`. Their memo key is the query plus `Ledger.revision`. They return `AnalysisQueryResult<List<BiggestEntry>>` and
  `AnalysisQueryResult<ByAccount>`
  (`packages/analysis/lib/queries/biggest_entries_query.dart:BiggestEntriesQuery`, `ByAccountQuery`;
  `app/test/ledger/analysis_history_tiles_query_test.dart`).
- `readCardStatement(accountID:)` wraps the domain query at today. An ineligible account returns
  a ready result with null value and the current Ledger revision (`analysis_queries.dart`;
  `packages/analysis/test/ledger_view_queries_test.dart`: `ineligibleCardIsNull`).
- `readPayableCards()` returns `AnalysisQueryResult<List<PayableCard>>` at today: the active card accounts
  with a statement day and a Payable above zero, in `payableCards` order (next cut, then account name,
  then account ID). Each `PayableCard` holds the account name, the domain `CardStatement` that
  `readCardStatement` returns for that account, and `daysToCut`, the whole days from today to `nextCut`.
  The list has no cap. Its memo key holds today and `Ledger.revision`,
  and it is ready immediately and carries the current Ledger revision
  (`packages/analysis/lib/queries/payable_cards_query.dart:PayableCardsQuery`;
  `app/test/ledger/analysis_payable_cards_test.dart`).

## Boot order

Exact and verified against `app_boot.dart`:

1. Create the store, one new store per boot; any throw → `failed`.
2. `store.setErrorHandler(handler)` before seeding, so a failing seed save surfaces through the
   save state. The handler forwards only while this boot is current.
3. `store.seedIfFirstLaunch(sampleSeedChanges)`.
4. `state = await store.load()`; throw → `failed`.
5. Create the `EventBus`.
6. Create `PersistenceProcessor(store, bus)` and call `processor.start()`.
7. Create `Ledger(state, bus)`.
8. Phase → `LedgerReady(ledger, persistence)`, a subclass of the payload-free `Ready`.

Any uncaught boot error lands in `failed(error)`; there is no partial-ready state. Each boot owns its
store, bus, processor and Ledger in a `BootAttempt` (`app/lib/boot/boot_attempt.dart`). A failed boot
releases them at once: flush when persistence is wired, then dispose, and dispose the store even when
an earlier step throws. A newer `start` or `retry`, or `AppBoot.dispose`, releases the older attempt
the same way; the older boot then stops at its next step and leaves the phase alone, and a store that
arrives late is disposed on arrival. `retry` shows `loading` at once and waits for outstanding releases
before `onRetry` closes the database, so a release can still flush. Each boot then reports the save
state `clear` before step 1 (see "Save state"). Provider
dependency direction is `appBootProvider → ledgerProvider → ledgerSessionProvider`;
`appPhaseProvider`, `bootControlsProvider` and `persistenceProcessorProvider` also derive from
`appBootProvider`. The cache follows Ledger identity across retries, while the save state is fed by
boot independently through `onSaveState` (`app/lib/boot/app_boot_provider.dart`).
`ledgerDatabaseProvider` is the sole boot owner of the shared `LedgerDatabase`; `storeProvider` builds
`DriftLedgerStore` from it. `AppBoot.onRetry` invalidates `storeProvider`, `ledgerDatabaseProvider`
and `databaseConnectionProvider`, ensuring a retry can reopen the database after a failed lazy
connection. Source: `app/lib/boot/persistence_providers.dart` - provider definitions;
`app/lib/boot/app_boot_provider.dart` - `appBootProvider`'s `onRetry`.

## Boot phase machine

`AppPhase` is `loading` (a centered SpendWise wordmark and accessible progress indicator),
`ready` (root shell), or `failed(error)`
(the wordmark, headline "Couldn't load your data", the friendly explanation, and a filled Retry
button that resets phase to `loading` and re-runs the whole boot). The Loading and Failed states
use the theme background, mount no shell navigation or destination Flows, and keep raw errors out
of the UI. The Failed content scrolls on short windows. `AppBoot` logs the raw error through
`AppLogger` (`app/lib/boot/app_logger.dart`, the only logging seam) when it enters Failed.

## Lifecycle hooks

`AppBoot` (a `ChangeNotifier`) acts only when phase is `LedgerReady`: `AppLifecycleObserver`
(`app/lib/ui/shell/app_lifecycle_observer.dart`) forwards each lifecycle change through
`BootControls.handleLifecycle` (`bootControlsProvider`, bound to `AppBootNotifier`) and
`AppBoot.handleLifecycle`, because `boot/` imports no Flutter widget library. On
`AppLifecycleState.resumed` it calls `ledger.commands.resolvePlans(now())`; on
`inactive`/`paused`/`hidden` it calls `persistence.flush()` (fire-and-forget). `resolvePlans` is
called once explicitly inside `start()` when entering `ready`, and again on each lifecycle resume
(`AppBoot.start`, `AppBoot.handleLifecycle`). `now` is `AppBoot`'s required `DateTime Function()`
field. `AppBootNotifier.build` passes `startOfDayUtc(clock())` with the clock from `clockProvider`:
UTC midnight of the *local* calendar day, not merely "a UTC instant." `.toUtc()` would preserve the
wall-clock instant and shift the day back for part of each local day on a device with a positive UTC
offset, delaying a recurring plan's due occurrence (issue #41). Backgrounding `flush()` is the
load-bearing durability moment: it pushes the debounced store's pending batch to disk before the OS
can kill the process.

## Clock seam

`clockProvider` (defaulting to `DateTime.now`) and `todayProvider`
(`startOfDayUtc` of the clock) give every screen one notion of today. A
`DayTicker` owned by `AppShell` invalidates `todayProvider` on app resume and
at each local midnight through a re-arming one-shot timer, cancelled on
dispose. `budgetsMonthChoiceProvider` is a nullable autoDispose user choice and
`budgetsMonthProvider` falls back to the month of today, so an unset month
follows a day rollover into a new month while a chosen month stays. The choice
resets when Budgets is left. A test pins today by overriding `clockProvider`. Source:
`app/lib/boot/clock_providers.dart` - `clockProvider`,
`todayProvider`; `app/lib/ui/shell/day_ticker.dart` - `DayTicker`;
`app/lib/ui/budgets/budget_list/budgets_month.dart` -
`budgetsMonthChoiceProvider`, `budgetsMonthProvider`; `app/lib/ui/shell/app_shell.dart` -
`_AppShellState`; `app/test/boot/clock_test.dart`.

## `resolvePlans`

`resolvePlans(now)` runs `state.resolvePlans(now)` inside `mutate`; the materialized entries,
updated plan cursors, and retired-plan changes land as one batch. Failures do not abort the
mutation - successful occurrences still commit and failures are dropped, to be retried on a later
sweep. Nothing in `Ledger` reports them; the Plans list derives its notices from
`LedgerState.blockedPlans` (`recurring-plans-and-accounting.md`). Sweeps run at boot, on resume, on Add
entry with Repeat, on Edit plan save, and on the plans notice Restore action. Restoring from the
Settings recycle bin does not sweep; missed entries are added at the next sweep.

## Save state

`appBootProvider`'s `onSaveState` callback sets `SaveStateNotifier.value`, so every save report
from the store's error handler (`persistence.md` §1) lands in `saveStateProvider`. The notifier starts at
`clear` and is not `autoDispose`, so its last value survives leaving Overview. `AppBoot` also reports `clear` when
each new boot attempt begins, after the older attempt is released, because a new store reports `clear`
only after a failure of its own and the released store can no longer report. `SaveBannerState` has three
values. `retrying` and `failedWillRetry` make Overview show the save notice, titled "Couldn't save changes"
with the body "Retrying.", and `clear` removes it. `overviewNoticesProvider` is the only reader, so no
other screen shows the save state (`overview-ui.md`). Source: `app/lib/boot/save_state.dart`,
`app/lib/boot/app_boot_provider.dart`, `app/lib/ui/overview/overview_notices.dart`.

## Seeding contract

`store.seedIfFirstLaunch(changes)` is gated on the store-meta `hasSeeded` flag, never on database
emptiness - a user who deletes everything is not re-seeded. On first launch it sets `hasSeeded =
true` first, then `enqueue(changes)`, then `await flushNow()`, so the seed is on disk before
`load()` runs and a crash mid-seed does not double-seed. The seed changes are produced by building
the sample dataset through the real Ledger mutation APIs into a fresh `LedgerState`, then taking
`seedChanges` - every money source, category, entry, and plan as an upsert, in the order
moneySources, categories, entries, plans. The Dart seed builder asserts/throws in debug, unlike
Swift's `try?`, so a validation tightening thins the seed loudly. The sample dataset covers a
transfer without category, an uncategorized expense, subcategory entries, a prev/current/next-month
spread, card-vs-checking sourcing, and two live plans (`app/lib/boot/seed_data.dart`).

Seed data is unchanged by these reads and remains independent of query presentation. Query contracts
use controlled test fixtures. A pure analysis read may also have a seed-figure test that builds the
sample dataset and pins its figures, so a later change to the seed fails that test by design.
`app/test/ledger/plans_outlook_seed_test.dart`,
`app/test/ledger/analysis_biggest_entries_test.dart` and
`app/test/ledger/analysis_by_account_test.dart` are examples. Mockup figures are never calculation
targets (`app/lib/boot/seed_data.dart`, `app/test/ledger/analysis_service_test.dart`,
`packages/analysis/test/today_period_queries_test.dart`).

## Gotchas and invariants

- `AnalysisCache.itemsSourceRevision` starts at -1, so the first refresh computes even when
  `Ledger.revision` is zero. Cache publication counts (`itemsRevision`) are not Ledger revisions; use
  `itemsSourceRevision` for snapshot identity
  (`app/lib/ledger/analysis_cache.dart`, `app/lib/boot/analysis_runtime.dart:ledgerSessionProvider`).
- `resolvePlans` has no calendar parameter; `ledger_state_plans.dart` works in fixed UTC, so the
  caller must pass UTC midnight of the correct *calendar day* at boot, on resume, and after plan
  creation - not merely any UTC-zoned instant. `.toUtc()` alone is the wrong normalizer here: it
  preserves the wall-clock instant, which shifts the day for a positive UTC offset. Use
  `startOfDayUtc(localDateTime)` (`calendar_day.dart`) on a local, non-UTC `DateTime` instead -
  `AppBootNotifier.build` is the boot-layer's instance of this pattern (see Lifecycle hooks above); the
  same pattern is applied at `EntryFormViewModel.save` and three budget ViewModels (#38).
- With `sync: true`, a subscriber callback runs inside `mutate`; subscribers must never call back
  into `Ledger.mutate` (Dart's synchronous controller throws on reentrant `add`). Neither ported
  subscriber does.
- `app/lib/boot/app_boot.dart`: a throw in the middle of start can wire persistence without reaching Ready, so the failed boot releases it. The initial launch fires no resume event. `dispose` cannot await, so it flushes first. `flushNow` covers only writes made before it, so teardown repeats the flush while anything new was published during it (`PersistenceProcessor.flushUntilIdle`), and only then closes the bus. Closing earlier would block the rollback of an import that fails during teardown.
- `app/lib/ledger/event_bus.dart`: handlers run inside `publish` and must not mutate the ledger.
- `app/lib/ledger/analysis_compute.dart`: the function sent to the isolate must not capture the calling instance, or it cannot be sent.

## Requirements

- `todayProvider` advances on resume and at local midnight; an unset month
  follows today into a new month while a chosen month stays.
  (`app/test/boot/clock_test.dart`)
- `Ledger` is the only object allowed to touch `LedgerState`; views never hold a `LedgerState`
  reference. (`ledger.dart`)
- Every successful non-empty commit increments `Ledger.revision` before publication and listener
  notification; rejected and empty commits leave all three unchanged
  (`app/lib/ledger/ledger.dart:_commit`, `app/test/ledger/ledger_revision_test.dart`).
- Persistence attaches during boot; the nullable session provider owns and attaches the cache
  on acquisition for its ready Ledger and obtains source revisions from that Ledger
  (`app/lib/boot/app_boot.dart`, `app/lib/boot/analysis_runtime.dart:ledgerSessionProvider`).
- A failed, replaced or torn-down boot leaves no store saving or reporting.
  (`app/test/boot/app_boot_release_test.dart`, `app_boot_retry_ordering_test.dart`)
- Seeding is gated on `hasSeeded`, not emptiness, and the flag commits atomically with the seed
  data. (`persistence.md` §7)
- `resolvePlans` is called on entering `ready` and on resume, always with UTC midnight of the
  correct local calendar day, never a `.toUtc()`-shifted instant. (`AppBootNotifier.build`,
  `AppBoot.start`, `AppBoot.handleLifecycle`)
