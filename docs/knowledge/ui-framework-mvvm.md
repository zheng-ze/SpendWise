# UI Framework (MVVM)

Last reconciled: 2026-12-27

## Feature overview

The presentation-layer architecture under `app/lib/ui/`: strict MVVM where a View holds no business
logic and imports neither `package:domain/` nor persistence, a ViewModel per View owns all state and
behavior, a Flow owns each feature folder's nested navigator, and `Step` is the plain-data signal a
ViewModel emits for a UI action it must not decide for itself. Shared formatting helpers live in
`app/lib/ui/format/`.

## Key files

- `app/lib/boot/ledger_backed_notifier.dart` - the `LedgerBackedNotifier` mixin: `ledger`
  (`LedgerReads`) and `analysisQueries` (`AnalysisReads`) getters that throw `LedgerNotReady` when
  not ready, and `updateState()` that applies a transform to the current `ViewState` and no-ops if
  the provider is disposed. It also holds `requireLedger`, `requireLedgerView` and `requireReads`.
- `app/lib/ui/common/base/step_channel.dart` - the `Step` contract: `StepChannel<S>` (a fire-and-forget
  emitter), the `StepEmitter<S>` mixin a notifier uses to own one, `listenToSteps`, which a consumer
  uses to listen to it, and `StepSubscription`, the one idempotent handle every listener returns.
- `app/lib/ui/common/base/flow_base.dart` - the Flow base: it takes its ViewModel from `stepNotifier`
  (through `StepListeningState`) and maps each `Step` to a push/pop on its own `Navigator` in
  `handleStepIn`.
- `app/lib/ui/shell/app_shell.dart` - the shell: no ViewModel, only the layout
  mode (`layoutModeProvider`), mounting one Flow per destination.
- `app/lib/ui/common/layout/` - the layout code every layer may use: `layout_mode.dart`
  (`LayoutMode`, `resolveLayoutMode`, `windowSizeProvider`, `layoutModeProvider`),
  `layout_mode_scope.dart` (`LayoutModeScope`), `window_binding.dart` (`WindowBinding`),
  `window_pane_scope.dart` (`WindowPaneScope`), `pane_host.dart` (`PaneHost`, `PaneScope`,
  `PaneDetail`, `PagePresentation`) and `pane_geometry.dart` (`resolvePaneGeometry`).
- `app/lib/ui/shell/shell_app_content.dart` - `buildShellAppContent` is the single
  `MaterialApp.builder` used by `SpendWiseApp`. It wraps the app in `WindowBinding`, which reads the
  root `MediaQuery` size before `SafeArea`, supplies it through a scoped `windowSizeProvider`
  override in a retained `ProviderScope` and publishes the resolved mode through a plain
  `LayoutModeScope` above the root `Navigator`. An explicit `layoutModeProvider` override in an
  enclosing scope wins over derived geometry. `windowSizeProvider` defaults to `Size.zero`, so
  fixtures without the binding resolve mobile to phone and desktop platforms to desktop.
- `app/lib/ui/shell/selected_destination.dart` - `ShellDestination` and
  `selectedDestinationProvider`. Only the shell reads or writes the selected destination.
- `app/lib/ui/shell/shell_navigation.dart` - `ShellNavigator` (`shellNavigatorProvider`),
  `shellNavigationLifetimeProvider` and `newPlanEntryRequestProvider`.
- `app/lib/ui/symbol_map.dart` - symbol-to-IconData mapping.
- `app/lib/ui/theme/` - `spendwise_colors.dart` (`SpendWiseColors` ThemeExtension with the
  Harbour glass light/dark tokens), `spendwise_text.dart` (`SpendWiseText` with the amount roles `hero`, `headline`, `row` and `small`
  and the plain roles `caption` (10), `body` (12) and `title` (14), the `semibold` and `medium` weight
  constants, the single `SpendWiseText.standard` instance that replaced the former light and dark
  instances, and the `context.colors` / `context.text` accessors), `edge_border.dart` (`edgeThickness`
  plus the `edgeSide`, `bottomEdgeBorder`, `topEdgeBorder` and `fullEdgeBorder` helpers that draw every
  hairline in the `edge` colour), `spendwise_theme.dart`
  (`buildSpendWiseTheme(Brightness)`), `category_palette.dart` (`CategoryPalette`, see Category
  palette below).
- `app/lib/ui/format/` - `money_format.dart`, `amount_style.dart`, `amount_input.dart`,
  `color_hex.dart`, `date_format.dart`, `amount_parse.dart`, `account_type_format.dart`,
  `analysis_bucket_name.dart`.
- Per-screen: `transactions/transactions_view_model.dart`, `stats/`, `accounts/`, `budgets/`,
  `settings/`, `overview/` (`OverviewFlow`, `OverviewNotifier`, `OverviewScreen`; see
  [overview-ui.md](overview-ui.md)).

## UI layers

Imports under `app/lib/ui/` only point down:

1. `shell/`
2. `money/`
3. the features: `accounts/`, `budgets/`, `overview/`, `plans/`, `settings/`, `stats/`,
   `transactions/`
4. `common/`
5. `format/`, `theme/`, `strings/` and `symbol_map.dart`

A feature never imports another feature, and any folder not named above counts as a feature.
BOUND-24 enforces this for code and BOUND-25 for the tests under `app/test/ui/`; neither has an
exception list (`tool/ui_layers.dart`, `docs/BANNED.md`). The result is that editing one feature
affects its own tests and the tests of the hosts that use it. Code two features need goes to a
concept folder in `common/` (`entries/`, `budgets/`, `accounts/`, `plans/`, `categories/`,
`layout/`). A named text constant lives beside the widget that uses it, and in `common/` only when
shared code uses it (I18N-3).

### Links between features

A feature cannot import the screen it leads to, so it takes a required constructor callback or
builder and a host supplies it. The hosts are `BootChrome` (`shell/boot_chrome.dart`) and
`MoneyFlow` (`money/money_flow.dart`).

- `onEntryOpened` (`EntryOpener`, `common/entries/entry_opener.dart`) on `BudgetsFlow`, `TrendsFlow`
  and `OverviewFlow` opens the entry editor.
- `trendsRouteBuilder` (`TrendsRouteBuilder`) on `TransactionsFlow` builds the Trends route.
- `registerBuilder` (`RegisterBuilder`) on `AccountsFlow` builds an account register.
- `OverviewFlow`'s navigation callbacks are wired by `BootChrome` to `ShellNavigator`.

The host closes over its own `ref`, which sits below the `WindowBinding` scope, and the feature
calls the callback with the tapped row's `context`, so sheet presentation resolves at the tap.
`budgetPaneProvider` cannot read a callback that `MoneyFlow` builds, so it returns a
`BudgetPaneFactory` that `MoneyFlow` calls with its `onEntryOpened`.

To add a link: declare the required parameter on the Flow (a shared typedef goes in `common/`),
pass it down to the widget that uses it, supply it in every host that builds the Flow, and add a
wiring test under `app/test/ui/shell/` or `app/test/ui/money/`. A link that changes destination or
Money segment goes through `ShellNavigator`.

To add a feature: create `app/lib/ui/<name>/`, importing only `common/` and the base layer, mount it
from `BootChrome` (with a `ShellDestination`) or `MoneyFlow`, and test it under
`app/test/ui/<name>/` with a shell-free host: `pumpApp`, `pumpWindowApp` or `WindowShell`
(`app/test/support/pump_app.dart`, `phone_shell.dart`). Behavior that a host owns is tested under
`app/test/ui/shell/` or `app/test/ui/money/`.

### Sheet navigation rail

An AppSheet on open may draw the navigation rail above itself, and the sheet code sits below the
shell. `AppSheetRoute` therefore draws whatever `SheetNavigationScope`
(`common/sheets/sheet_navigation_scope.dart`) holds, when the route sets `showsNavigation` and the
presentation is open. `buildShellAppContent` fills the scope with `SheetRailOverlay`
(`shell/sheet_rail_overlay.dart`) above the root `Navigator`; the overlay selects the destination
and then pops the sheet. With no scope, as in a feature test, no rail is drawn.

## Architecture rules

- **View** imports no domain or persistence code, calls named methods on its ViewModel taking only
  raw unparsed values (a `String`, a `bool`), and depends on the ViewModel's abstract interface
  type, never the concrete class. It never parses, validates, or interprets a value; that is the
  ViewModel's job.
- **ViewModel** implements a per-screen abstract interface, owns all state for exactly one View, and
  is exposed by a thin Riverpod provider that is not the ViewModel. A screen that loads data uses
  `AsyncNotifier<ViewState>`, so the View renders via `AsyncValue.when(data:, loading:, error:)`. A
  view model that computes its state synchronously from `LedgerState` has no loading branch.
- **Flow** is a `ConsumerStatefulWidget` owning one feature folder's nested `Navigator` scoped with
  a local `GlobalKey<NavigatorState>`; it names its ViewModel with `stepNotifier`, and the base listens to
  that `StepChannel` and maps each `Step` to a push/pop. A master/detail Flow also hands
  `SelectedDetailController` an `openSteps` that listens to the shown detail's channel. The View never touches navigation.
- **Step** is a sealed per-Flow type carrying only plain data (e.g. `BudgetSelected(String id)`), no
  `Widget` or `BuildContext`. A ViewModel emits it with `emitStep` on the `StepChannel` its notifier owns
  (the `StepEmitter<S>` mixin). The channel is fire-and-forget: `emit` delivers the Step synchronously
  to the listeners attached at that moment and stores nothing. With no listener the Step is dropped; there
  is no pending Step, no replacement rule and no clear. A consumer that ignores a Step needs no cleanup
  and causes no repeat delivery, and a data refresh neither emits nor re-delivers a Step. View state
  never carries a Step. An emit after the notifier is disposed is a no-op, and the channel survives
  rebuilds because a notifier instance does. A consumer that needs a Step to outlive the moment of
  emission owns that wait itself (see the Add session). Every form view model has its own sealed Step
  type, and the hosting Flow or sheet adapts it. `listenToSteps` also holds a subscription to the
  notifier, so an `autoDispose` provider stays alive while its Flow listens. Every consumer (Flow,
  sheet form, `SheetSession`, the Add session, the detail controller) holds a `StepSubscription` and
  closes it once; closing twice is safe.
- **Shared Add presenter** - `openNewEntry` (`app/lib/ui/transactions/entry/new_entry_presenter.dart`)
  is the single entry point for creating entries: it pushes the null-key `EntryForm` (keyed
  `'new-entry-form'`) with `showAppSheet` on the root navigator, and the route takes its
  presentation from the layout mode. The container-local `NewEntryPresentationController` (read through
  `newEntryPresentationControllerProvider`) owns one private Add session per accepted request.
  The session holds a unique identity, the initiating context and ref, the exact root
  `AppSheetRoute` (exposed by the optional `showAppSheet(onRouteCreated:)`), one form Step
  listener, at most one held Step and one completion `Completer`. Ownership is acquired synchronously before
  initialization; a duplicate request, including one made while the outgoing route is still
  animating, returns an immediate no-op `Future`, and only the accepted invocation returns the
  session completion. The controller invalidates the null-key form and receipt providers, starts an
  initialization attempt bound to the session lifetime, subscribes to form Steps, and installs the
  sheet before awaiting that attempt. The route immediately hosts the loading form; a failed load
  leaves the same route open with an explicit Retry action. Retry invalidates only the form provider,
  and the optional scoped source prefill applies once on the first successful attempt. Eligibility
  checks include the owner context, session identity and exact route's `isActive` after awaiting.
  On `EntryDismissRequested` the Add session calls its idempotent `close`. `close` retires the
  session, then pops through the captured Navigator when the Add route is current, or removes only
  that exact route with `removeRoute` when a picker or unrelated route covers it. Covering routes
  stay intact, except the tracked receipt chooser removed during cleanup; their later results are
  rejected by the retired session guard. Retirement is idempotent and also runs on `route.popped` (barrier dismissal, Back) and on route removal, so a
  Navigator teardown that skips `popped` still retires. Ownership releases at `route.completed`,
  which fires after the reverse transition and disposal. Shared sheet occupancy also lasts until
  that route completes, keeping the sheet composition through its exit animation.
  Every exit converges on the session's idempotent `retire`: successful save
  (`EntryDismissRequested`), Back, barrier dismissal, external route removal, owner teardown and container
  disposal. `retire` closes the Step listener, drops the held Step, marks the plain lifetime token retired so presenter,
  picker and crop continuations stop, and schedules invalidation of
  `receiptEntryCoordinatorProvider(null)` in a microtask outside any lifecycle or tree-finalization
  callback. The controller releases ownership only after that invalidation has run, so a fresh Add
  never starts before the old receipt state is discarded. The coordinator's existing captured
  `initiatingRef.mounted` checks then reject an old scan's prefill and final state; receipt scan code
  is unchanged. `EntryFormNotifier.bindAddLifetime` lets the presenter gate only `save`,
  `requestScan` and `applyCroppedDocument` on the live session; an unbound form (Edit) is ungated. A failed Ledger save is not retirement: the session, route, draft and error stay.
  `AppShell` captures the controller when it opens Add and calls `ownerDisposed` from `dispose`
  without reading `WidgetRef`. Owner disposal retires the session; with an installed route it removes
  the route without animation in a microtask (an already outgoing route is left to finish), and with
  no route it releases after deferred cleanup. A late initialization result cannot revive a retired
  session. Other callers rely on the context and session rechecks after awaiting. Container disposal
  runs `NewEntryPresentationController.dispose`,
  which touches only captured state: it retires and defers removal of a surviving route to a
  microtask, and the accepted request still completes at that route's `completed` (it completes
  directly only when no route is installed). A presentation failure is reported once; a route
  created but never installed is disposed, and an installed one is removed and released at `completed`. No process-global state exists.
  The session installs exactly one form Step listener before pushing the route, but dispatch waits
  for the Add route's first mounted frame, because the channel stores nothing. Until that frame the
  session holds only the latest received route Step (a dismiss Step is never held); on the first mounted frame it dispatches that Step
  once and forgets it, and every later Step dispatches at once. Dispatch rechecks eligibility, then
  goes through `dispatchEntryFormStep`; a Step emitted during dispatch is delivered to the same
  listener as a new occurrence. Retirement drops the held Step. Add passes `isCurrent` to every source, destination, category, recurrence,
  date, end-date and crop helper, which check it after each await before mutating; Edit passes its own ownership check. Resize replaces neither the listener, the held Step
  nor the session identity.
  Add's private session controls duplicate admission and asynchronous eligibility. Shared sheet
  occupancy comes from installed `AppSheetRoute`s through `sheetOccupancyProvider`, rather than
  an Add-specific presentation provider. A resize neither restarts the session nor invalidates the
  form or coordinator nor replaces the subscription or route, so the draft, auxiliary picker routes
  and captured Money source survive threshold crossings.
  `AppShell` routes its phone, open and desktop Add controls through one callback. It captures a source
  through a constructor-injected getter (`activeMoneySourceProvider`) that
  reads the source on demand from the live Accounts Navigator through `accountsNavigatorKeyProvider`
  (`app/lib/ui/money/money_flow.dart`). The getter returns the preferred source ID of the
  top route when that route is a scoped Transactions route, and null when the Accounts segment is not
  mounted, which includes every state where Money is not selected. Scoped Transactions routes carry their preferred source ID. There is no `ProviderScope`, shared lock provider, nested `Navigator` or new Flow.
  (`app/lib/ui/transactions/entry/new_entry_presenter.dart`,
  `app/lib/ui/transactions/entry/steps/entry_step_handlers.dart`)
- **Shared Edit presenter** - `openEditEntry`
  (`app/lib/ui/transactions/entry/edit_entry_presenter.dart`) opens an existing entry directly as an
  editable `AppSheet` with no read-only step. The container-scoped
  `EditEntryPresentationController` (`edit_entry_presentation_controller.dart`,
  `editEntryPresentationControllerProvider`) takes the host builder from `openEditEntry`, so the host and
  the presenter never import each other. It guards duplicate
  opens, invalidates `entryFormViewModelProvider(entryId)` on every open so each open starts from
  persisted values, and tracks one owner per entry through claim tokens. `EditEntryHost` claims
  ownership, listens to the form view model's Steps and dispatches them from its own context with
  the sheets taking their presentation from the layout mode. It removes still-active picker routes on dispose and
  shows a load alert with Retry. Callers are `BootChrome`, `MoneyFlow` and `TransactionsFlow`; the
  entry rows, the budget counted row and `OverviewFlow` reach it through `onEntryOpened`; on open and
  desktop layouts the unscoped History hosts the same `EditEntryHost` in the shell detail pane
  through `_HistoryPaneHost` and `historyEntrySelectionProvider` (see
  [transactions-ui.md](transactions-ui.md)). Drafts live in the keep-alive
  `entryFormViewModelProvider` family until the next open invalidates them.
- **State lifetime** - State lives exactly as long as its own view is in the view hierarchy. A view
  covered by a pushed route is still in the hierarchy and keeps its state; History keeps its
  selected month while Trends is pushed over it and after Back
  (`app/test/ui/shell/destination_lifetime_test.dart`). When the view itself is popped or unmounted
  (a route pop, or a destination or Money segment switch), all of its state resets. The shell mounts
  only the selected destination and Money mounts only the visible segment, so leaving either disposes
  its Flow, Navigator and view models, and entering it builds them fresh. There are no parent-owned
  or cross-view caches and no manual invalidation, except for the exceptions listed after the owners.
  Each piece of state has one owner:
  1. Derived view state is an `autoDispose` provider scoped to its view. Its view model computes the
     state synchronously from `LedgerState`, listens to the ledger itself and removes that listener
     in `onDispose`, and carries UI-only state (expanded rows, editing) across
     ledger changes by reading its own previous `state.value`. A view model outlives its view only
     when it holds state that cannot be rebuilt cheaply from the ledger; the exceptions are listed
     after the owners.
  2. Presentation state shared inside one Flow or screen lives in an `autoDispose` provider that its
     own mounted views keep alive.
  3. Presentation state used by one widget lives in that widget's `State`.
  4. Navigation position belongs to whoever owns the `Navigator`. It is read on demand from that
     owner and never cached.
  5. One-shot Steps are emitted on a `StepChannel`, consumed by the Flow and never retained.

  A synchronous view model has no loading state. A build that fails ends in `AsyncError` and the View
  shows an error state, never a spinner: `AsyncValueView` renders `LoadErrorView` with a Try again
  action that invalidates the provider, builds the data when a value exists, and otherwise renders
  nothing. These providers set `retry: (_, _) => null`, because
  Riverpod's default retry reports a failed build as `AsyncLoading` and retrying a ledger-derived
  build cannot succeed.

  The sheet-form view models are not yet under the no-manual-invalidation rule.
  `accountFormViewModelProvider`, `sourceEditFormViewModelProvider`, `entryFormViewModelProvider` and
  `receiptEntryCoordinatorProvider` are invalidated by hand (in `account_form.dart`,
  `source_edit_form.dart`, `new_entry_presenter.dart` and `edit_entry_presenter.dart`). `categoryFormViewModelProvider`
  and `entryFormDisplayProvider` have no manual invalidation and live for the container's lifetime, so
  a reopened category form may show a previous draft. That has not been reproduced.
  `planFormViewModelProvider` is autoDispose, so it resets once nothing watches it.
- **One ViewModel per View**; shared presentation widgets own no ViewModel because they never read
  Riverpod state (zero `ConsumerWidget`/`WidgetRef` usage).
- **AppShell** gets no ViewModel: its only state is the layout mode, no async
  loading, no domain import. `layoutModeProvider`
  (`app/lib/ui/common/layout/layout_mode.dart`) resolves `LayoutMode.phone`,
  `LayoutMode.open` or `LayoutMode.desktop` from fixed platform
  facts (`platformInfoProvider` in `app/lib/boot/platform_info.dart`, the only
  reader of `kIsWeb` and `defaultTargetPlatform`, captures `isWeb` and `TargetPlatform` once
  per root container) plus the current logical window size
  (`windowSizeProvider`). Web, macOS, Windows and Linux always resolve
  to desktop at any window size; the Fuchsia desktop fallback is preserved. Native desktop windows have a 900 by 600 logical minimum so a docked sheet column stays usable.
  On iOS and Android the mode is open exactly when the window is at least
  600 dp wide and at least 480 dp high (`openModeMinWidth`,
  `openModeMinHeight`, both inclusive), otherwise phone, following window
  size changes at runtime in both directions with no hysteresis. Phones are locked to portrait where the platform honours the request (iPhone `UISupportedInterfaceOrientations` lists portrait only; Android `MainActivity` requests portrait through `requestedOrientation` while `smallestScreenWidthDp` is below 600 and re-applies on configuration change), but Android multi-window can ignore the request and still present a landscape-shaped window; tablets and unfolded foldables keep every orientation, and the 600 x 480 dp rule and its landscape-window tests are unchanged and still cover those cases. The
  inspected Flutter 3.47.4 iOS embedder reports no display features, and the
  rule ignores display features on every platform. Phone and open share one
  stable Scaffold and content Stack, and the body builder for the selected destination is resolved
  through one explicit destination map keyed by `ShellDestination`, never `enum.index`. Only the
  selected destination is mounted, under a `KeyedSubtree` keyed by the destination. Only chrome and
  the content gutter change between phone and open, so a phone/open switch keeps the selected
  destination's Flow State, Navigator State and nested routes. Desktop keeps its own scaffold with
  the same destinations.
  `ShellDestination` (`overview`, `history`, `money`, `settings`)
  defaults to `overview`. Phone shows a rounded five-position bar in exactly
  this order: Overview, History, Add, Money, Settings. Add is the exact-centre
  action: an action control with button semantics that opens the shared
  `openNewEntry` presenter without changing the selection and is never
  selected. Open shows a vertical rail docked bottom right in the order
  Overview, History, Money, Settings, Add (`openRailWidth` 54,
  `openRailRightInset` 9, `openRailBottomInset` 10, `openRailCornerRadius` 18,
  all dp); Add is a filled accent action that is never selected and opens the
  same presenter. The rail keeps labelled button semantics with 48 dp minimum
  hit targets, scrolls vertically when height or text scaling requires it, and
  renders no header gear. Open content reserves an `openRailGutter` of 72 dp
  for existing single pages.
  Desktop shows a sidebar with the SpendWise wordmark, Overview,
  History, Money, an Add entry button, flexible separation and
  Settings at the bottom. Overview hosts `OverviewFlow`, Money hosts
  `MoneyFlow`, History hosts the unscoped `TransactionsFlow`, Settings hosts
  `SettingsFlow`. History's root has no back control and no phone back-to-Overview
  control; its Navigator and selected date survive phone and open resizes while
  History is selected, and reset when another destination is selected and
  History is unmounted. Overview's View History selects History
  on every layout and pushes no route. There is no Trends destination in the
  shell. There is no header gear and no shell Add FAB.
  `ShellNavigator` (`shellNavigatorProvider`, `app/lib/ui/shell/shell_navigation.dart`) is how the
  shell changes destination on a feature's behalf: `openHistory`, `openHistoryTrends`,
  `openMoney(segment)`, `openBudget(budgetID)` and `openNewPlanEntry`. Each sets the segment or
  request before the destination. `shellNavigationLifetimeProvider` in the same file keeps
  the History, segment and budget targets alive while `AppShell` is mounted, and resets the Money
  segment to Accounts when the destination leaves Money. Add each new navigator target to it.
  `openHistoryTrends` raises `historyTrendsRequestProvider`
  (`app/lib/ui/transactions/history_trends_request.dart`), a `OneShotRequestNotifier`
  (`app/lib/ui/common/base/one_shot_request.dart`) whose `consume(request)` clears only the matching
  request. The unscoped History Flow handles it as described in
  [transactions-ui.md](transactions-ui.md).
  `PaneScope` supplies the mode, shared `splitOffset`, `sheetCovered` and `sheetPresented`.
  `sheetPresented` means at least one AppSheet is installed or exiting, including
  forms and pickers. Coverage is narrower: a sheet covers the shell only when its nearest
  non-AppSheet predecessor is the shell route. A sheet over a foreground root page therefore
  contributes occupancy without shifting the shell beneath it.

  `PaneHost` passes bounded constraints and either `PagePresentation.fullPage` or
  `singleColumn` to its page builder. On open and desktop, an exposed detail occupies the right
  column. While the shell is sheet-covered, that current detail shifts left and the list is hidden;
  clearing selection reveals the list, and selecting another detail shifts the new current detail.
  Phone has no shifted pane. With no detail, open and desktop coverage narrow the list into the
  left column beside the docked right-column sheet.
  The page slot always retains its `Align`, sizing, isolation and `MediaQuery` ancestry.
  `_InactivePaneIsolation` toggles Offstage, tickers, focus, semantics and pointer access while
  preserving the page's Flow and Navigator State. A present detail keeps its keyed `_DetailPaneState`
  and body ancestry through shifting; clearing the detail genuinely removes its subtree.
  `PaneDetail.onClose` is optional. The host supplies a Close control only when that callback is
  present; Budgets omits it. A floating action appears only for the current open page while
  no AppSheet is installed or exiting. (`app/lib/ui/common/layout/pane_host.dart`)

  `resolvePaneGeometry` is shared by shell and root sheets. Open splits at the physical window
  midpoint, translates the left column through the left safe inset and reserves the 72 dp rail
  gutter once. Desktop splits the safe content remaining after `desktopSidebarWidth` and
  the `edgeThickness` sidebar divider equally, ends at the right safe inset and reserves no rail gutter. The
  desktop sidebar remains mounted. (`app/lib/ui/common/layout/pane_geometry.dart`,
  `app/lib/ui/shell/app_shell.dart`, `app/lib/ui/shell/desktop_sidebar.dart`)

  Selected detail belongs to the feature. Budgets and Plans use a managed root detail page only on
  phone, reconciled by the shared `SelectedDetailController` after the frame from current selection,
  mode and AppSheet occupancy. Entering open or desktop removes that tracked page as a
  presentation-only change. A matching phone page stays when a sheet opens; a new phone push waits
  until every AppSheet completes. User Back clears the selection, while Flow-owned removal preserves
  it. See [budgets.md](budgets.md) for the route completion and subscription contracts
  (`app/lib/ui/common/navigation/selected_detail_controller.dart`,
  `app/lib/ui/budgets/budget_list/budgets_flow.dart`). Trends is an in-page exception to this managed
  selected-detail presentation: open and desktop modes compose its selected-period content in
  `TrendsOpenLayout`, while Category Detail remains a nested route opened by the Trends Flow
  (`app/lib/ui/stats/trends_flow.dart`,
  `app/lib/ui/stats/trends/trends_open_layout.dart`).
  Every visual value in the shell chrome is a named constant.
  `BootChrome` supplies the four feature builders and `AppShell` invokes only the builder of the
  selected destination.
   (`app/lib/ui/shell/app_shell.dart`, `app/lib/ui/common/layout/layout_mode.dart`,
   `app/lib/ui/shell/boot_chrome.dart`)
- **Settings hosting** - `BootChrome` supplies `SettingsFlow` in the Settings slot, built without
  `onEnded`, so its root screen shows no back control. `AppShell` mounts Settings
  only while `ShellDestination.settings` is selected. Selecting Settings only writes
  `selectedDestinationProvider`. Back pops Settings child routes; at the root it preserves the
  selection. Leaving Settings disposes the Flow and its child routes, and returning builds Settings
  fresh at its root.
  (`app/lib/ui/shell/app_shell.dart`, `app/lib/ui/shell/selected_destination.dart`,
  `app/lib/ui/shell/boot_chrome.dart`, `app/lib/ui/settings/settings_flow.dart`)
- **Flow Back handling** - `FlowBaseState` wraps its nested `Navigator` in Flutter's
  `NavigatorPopHandler`. With depth, system Back and the iOS edge swipe pop the Flow's own
  `Navigator` (`goBack`); at the Flow's root they pass to the enclosing route, so a route-hosted
  Flow's route pops directly and a shell destination Flow's root hands Back to the shell (the system
  may close the app). `goBack` (the on-screen back control when `showsOwnBackButton`, and other
  direct callers) still calls `onEnded` at the root, but root system Back and the swipe bypass
  `onEnded` because the enclosing route pops directly. Because only the selected destination is
  mounted, only that destination's Flow handles Back. A Flow that must refuse Back wraps `super.build`
  in its own `PopScope`. `FlowBase` reads no shell
  providers. Add drafts are scoped to their sheet, as described in [budgets.md](budgets.md).
- **Settings teardown** - a Step emitted while no Flow listens is dropped, so nothing navigates after
  Settings unmounts.
  (`app/lib/ui/settings/settings_root_view_model.dart`)

## Notifier conventions

Every ViewModel backed by the app's single `Ledger` uses the `LedgerBackedNotifier` mixin rather
than repeating its ledger accessor and state-update helper. A ViewModel with no `Ledger` dependency,
or one needing a different state-update shape, has no obligation to use it.

ViewModels read the ledger through `LedgerReads` from `ledgerReadsProvider` and write through the
command provider of each set they use (`entryCommandsProvider`, `accountCommandsProvider`,
`categoryCommandsProvider`, `planCommandsProvider`, `budgetCommandsProvider`). UI code imports only
the interface side of `app/lib/boot/`; the provider layer, its bindings and the test override helpers
are in [ledger-runtime.md](ledger-runtime.md), "Provider layer".

A ViewModel that wraps a plain `ChangeNotifier` service (for example `AnalysisCache`) inside
`build()` must await that service's async work there, not fire it and forget it; starting the work
without awaiting lets the service's listener write fresher state before Riverpod installs `build()`'s
value, which then overwrites it. (issue #38)

## Formatting rules

- **Theme** - `buildSpendWiseTheme(Brightness)` maps the Harbour glass tokens onto the material
  scheme (primary action, surface, raised surfaces, text, subtext, control/edge outlines, error),
  sets the bundled InstrumentSans family, a filled-button theme for primary actions with text and
  outline themes for secondary actions, underline-only inputs in the focus colour, and sheets on the
  raised token. `surfaceContainerHighest` maps to the tint token, so neutral tracks and inset rows
  stay visible on white light-mode surfaces. Widgets read tokens through `context.colors` and amount
  roles through `context.text`.
  (`app/lib/ui/theme/spendwise_theme.dart`)
- **Font** - Instrument Sans static TTFs (Regular 400, Medium 500, SemiBold 600, Bold 700) are bundled
  under `app/assets/fonts/instrument_sans/` with the OFL text; the licence is registered through
  `LicenseRegistry.addLicense` in `main()`. There is no font network fetch.
  (`app/pubspec.yaml`, `app/lib/main.dart`)
- **Currency** - `formatMoney(Decimal, {symbol})` renders `S$3,200.00` with comma grouping and
  Decimal half-even rounding, never converting through `double`; `symbol: false` renders the bare
  `3,200.00`. `formatSignedMoney` adds an explicit sign (`+S$3,032.60`, `-167.40` bare). Headline,
  hero, band and widget amounts show the symbol; list rows and per-row breakdown amounts are bare.
  The single-currency assumption is deliberate, so a future multi-currency change is one edit.
- **Amount sign and colour** - `AmountStyle.of(context, {kind, signedValue})` replaces the removed
  `AmountColors`. Colour follows kind or sign only: income or positive uses the income token, expense
  or negative uses the expense token, transfer or zero uses the text token. There is no category or
  colour parameter, so an amount is never coloured by its category. A negative `signedValue` takes
  the expense token even when `kind` is income, so a negative is never shown in the income colour.
  `AmountText` (same file) is the shared signed-amount `Text`: `AmountText(amount:, kind:)` formats a
  `Decimal` through `formatSignedMoney` without the symbol, `AmountText.formatted` takes a preformatted
  string, and `AmountTextSize.small` or `row` picks the `SpendWiseText.small` or `row` role, coloured
  through `AmountStyle`. (`app/lib/ui/format/amount_style.dart`)
- **Amount input** - sanitizer strips to digits and one `.`, max 2 fraction digits, dropped not
  rounded; only the balance field allows a leading `-`.
- **colorHex** - parses `#RRGGBB` or `RRGGBB`; malformed falls back to gray; writing back emits
  `#RRGGBB` uppercase, components clamped 0–255.
- **Dates** - day header, month/year label, week range (exclusive end → subtract a day), and plan
  next-occurrence formats; percentages via `.percent`.
- **Neutral vs semantic color** - neutral label text uses theme `onSurface`; amount roles use the
  income, expense and text tokens through `AmountStyle`, never fixed hex or `Colors.*`.
- **Confirmations** - `showConfirmation<T>` pushes on the root
  Navigator and returns the caller's result; dismissal returns null. Open mode
  places the bounded dialog over the combined page and detail region, ending
  before the 72 dp rail gutter. A transparent full-window route barrier blocks
  the rail, while an IgnorePointer layer dims only the pane region. The open
  dialog has a 308 dp maximum width and bounded scrolling. Phone and desktop
  remain centred over the full window. Delete and recycle-bin purge helpers
  use this route and map null to false, preserving their wording and results. The shared
  `showDestructiveConfirmation` (`app/lib/ui/common/feedback/destructive_confirmation.dart`) also uses
  it, for the budget delete, the plan delete and the recycle-bin purge. It is a plain modal route that
  sheet occupancy does not track, and it returns only after the dialog route completes unless the
  caller passes `awaitExit: false`, as the import does. With `blocking: true` the route ignores
  barrier taps and Back, and dims the rail too; the import progress dialog uses this. `DialogCard`
  (`dialog_card.dart`) is the card both dialogs share. The
  `SwipeRow` confirmation (`showDeleteConfirmation`) is a separate custom Dialog and is not migrated.
  (`app/lib/ui/common/feedback/confirmation_route.dart`,
  `app/lib/ui/common/feedback/delete_confirmation.dart`,
  `app/lib/ui/settings/recycle_bin/recycle_bin_purge_dialog.dart`)
- **Destructive confirmation styling** - the confirm action is a filled button
  in the error token with the on-action label colour; cancel stays text.
  (`app/lib/ui/common/feedback/delete_confirmation.dart`)

## Shared feature helpers

These helpers were extracted when Plans was built and migrated the existing Budgets, Accounts,
Overview, History and Recycle bin callers without behavior change, except for the purge timing noted
under the confirmation helper.

- **`sheetPresentationOf(context)`** (`app/lib/ui/common/sheets/sheet_presentation.dart`) maps the
  shell layout mode to `AppSheetPresentation`, falling back to phone without a scope.
  `sheetPresentationForMode` is the pure mapping. `AppSheetRoute` applies both itself, so no caller
  passes a presentation. The route reads the mode once in `install` from the Navigator's context with
  `LayoutModeScope.read`, so the barrier is right on the first frame. That read creates no dependency:
  a Navigator that depended on the scope would rebuild its routes on every mode change. Later changes
  arrive through the sheet page, which depends on the scope. A test that needs another presentation
  puts a `LayoutModeScope` above the Navigator through `MaterialApp.builder`.
- **`IdSelectionNotifier`** (`app/lib/ui/common/base/id_selection.dart`) is a `Notifier<String?>` with
  `select` and `clear`. `selectedBudgetProvider`, `selectedPlanProvider` and
  `HistoryEntrySelectionNotifier` use it; the History notifier overrides `build` for its phone reset.
- **`ClosablePane`** (`app/lib/ui/common/layout/pane_host.dart`) is a record of a `PaneDetail` and a `close`
  callback. `budgetPaneProvider` and `planPaneProvider` return `ClosablePane?`, and `MoneyFlow` watches only
  the visible segment's provider, with a `PopScope` that closes the pane.
- **`showDestructiveConfirmation`** (`app/lib/ui/common/feedback/destructive_confirmation.dart`) shows a
  titled AlertDialog through `showConfirmation`, with Cancel and a filled error-token confirm
  button. It returns false on Cancel, Back or an outside tap, and by default returns only after the
  dialog route completes. Budget delete, plan delete and recycle-bin purge use it. Purge previously returned before
  the dialog finished its exit animation; now it waits.
- **`DateBadge`** (`app/lib/ui/common/lists/date_badge.dart`) renders a day over a month in a column whose
  width scales with the text scaler, used by Overview's Coming up rows and by Plans rows.
- **`FormSheetLoading` and `FormSheetLoadError`** (`app/lib/ui/common/sheets/form_sheet_load_states.dart`)
  are the loading and load-error states of a form AppSheet. The caller supplies the title, message and
  footer. `FormSheetAsyncHost<T>` in the same file composes them from an `AsyncValue<T>`: it calls its
  `builder` when a value exists, shows `FormSheetLoading` while there is neither a value nor an error,
  and otherwise shows `FormSheetLoadError` with a `PrimaryButton` labelled `loadErrorRetryLabel`
  ('Try again', defined in `load_error_view.dart`) that calls `onRetry`. The budget form, budget limit
  editor, Plan form, account form, source edit form and category form use `FormSheetAsyncHost`.
- **`showFormSheetThenInvalidate`** (`app/lib/ui/common/sheets/show_form_sheet_then_invalidate.dart`)
  opens a form AppSheet, waits for the route's `completed` future and then
  invalidates the given draft provider on the supplied `ProviderContainer`, so a dismissed sheet never
  leaves a stale draft. `showAccountFormSheet` and `showSourceEditFormSheet` use it.
- **`IconMedallion`** (`app/lib/ui/common/lists/icon_medallion.dart`) is the tinted rounded square that
  holds an icon. `IconMedallion.row` is 30 dp for list rows and `IconMedallion.empty` is 44 dp for empty
  states; the icon takes `colors.action` unless `iconColor` is given. `MedallionRow` (default leading),
  `EmptyState`, `AccountRow` and `TransactionCell` use it.
- **`BreakdownRow`** (`app/lib/ui/common/lists/breakdown_row.dart`) is the category breakdown row: a
  colour swatch, a name over a caption, an `AmountText.formatted` amount, an optional bottom edge when
  `divided` and a chevron with an `InkWell` when `onTap` is set. Trends' breakdown and the category
  detail breakdown use it.
- **`SectionLabel`** (`app/lib/ui/common/lists/section_label.dart`) is the small subtext
  label above a group, with optional padding. Settings, the category list and form, the symbol picker
  and Budget detail use it.
- **`EdgeDivider`** (`app/lib/ui/common/lists/edge_divider.dart`) is a one-pixel `edge`-colour line,
  horizontal by default or vertical with `axis: Axis.vertical`. The shell's sidebar boundary, the
  Settings category list, the recycle bin sections and the entry form rows use it.
- **`PageHeader`** (`app/lib/ui/common/navigation/page_header.dart`) is the one header for every screen with a back control: Trends, Category detail, Budget detail, Plan detail, History, document crop, the Categories list and the Recycle bin. No screen draws its own `AppBar`. It takes a title, an optional back callback (`BackButton` when set), a `disabledBack` flag that draws an inert back arrow, an optional subtitle and an optional trailing action, and sets the title in the headline style's medium weight.
- **`PeriodStepper`** (`app/lib/ui/common/navigation/period_stepper.dart`) is the previous and next
  arrow pair around a centred label. A disabled arrow draws a dashed outline. The daily list and the
  Trends controls use it.
- **`ChoiceTile`** (`app/lib/ui/common/pickers/choice_tile.dart`) is a `ListTile` that pops its `value`
  from the enclosing route when tapped, with an optional leading icon and a check mark when `selected`.
  The recurrence, ends, receipt and budget edit action sheets use it.
- **`InlineSpinner`** (`app/lib/ui/common/feedback/inline_spinner.dart`) is a 20 dp
  `CircularProgressIndicator` with a 2 dp stroke, used by the new-entry rows.
- **`AppLinkButton`** (`app/lib/ui/common/buttons/app_link_button.dart`) is a text button with a
  trailing chevron and a caller-supplied colour. Overview's Recent section and the Trends detail action
  use it.
- **`SheetSession`** (`app/lib/ui/common/sheets/sheet_session.dart`) holds one sheet's route, provider
  subscription, Step listener close callback and retired flag. It provides `retire` (idempotent, closes the subscription and removes
  the route after the frame), `dismiss` (delegates to the top-level `dismissSheetRoute`, which pops when
  current and removes when covered) and `end` (closes the Step listener and the subscription and clears them). There is no
  `endWhenCompleted`; callers end a session in `route.completed.then(...)`. Budgets' form and edit
  sessions and Plans' edit session compose it.
- **`SelectedDetailController`** (`app/lib/ui/common/navigation/selected_detail_controller.dart`)
  keeps a feature's phone detail page reconciled with its selection. It takes the selection as a
  `NotifierProvider<IdSelectionNotifier, String?>` and clears that selection itself when the ledger
  instance is replaced, so it takes no clear callback. It also opens, replaces and closes the feature's
  owner subscriptions for the shown ID, and reports shown-ID changes so the feature can retire its
  sheet session. Budgets and Plans use it. See [budgets.md](budgets.md).
- **`FormSheetRow`** (`app/lib/ui/common/inputs/form_sheet_row.dart`) is the labelled row inside a form
  AppSheet, with a trailing widget and an optional tap. Plan form, budget form and account form use it.
- **`OpenSplitLayout`** (`app/lib/ui/common/layout/open_split_layout.dart`) lays out a primary and a
  secondary column at a 3:2 flex ratio with a named gap. Plans is the first caller.

## Typed routes

Every pushed screen is a typed route class that extends `AppPageRoute<T>`
(`app/lib/ui/common/navigation/app_page_route.dart`), which wraps `MaterialPageRoute` so every
transition stays the platform default. A route class owns its data as typed fields (for example
`PlanDetailRoute(planID:)`, `MoneyTransactionsRoute(preferredSourceId:)`), declared beside its flow
or screen. `pushAppRoute(context, route, rootNavigator:)` in the same file is the only call that
pushes a route; `showAppSheet` and `showConfirmation` use it too. A route is never identified
by a name string and never carries `RouteSettings` arguments, so renaming a field or a screen fails
at compile time. A Flow builds its first route with `onGenerateInitialRoutes` and a `FlowRootRoute`.

The `NAV-1` to `NAV-6` bans (`docs/BANNED.md`) enforce this: raw page routes and `Navigator` push
calls outside the seam, named routes and `RouteSettings`, untyped route arguments, `pop` or a seam
push after an `await` without a `mounted` check, the stock dialog and bottom-sheet functions, and
`WillPopScope`. The route layer stays on nested Navigators rather than `go_router` because each
destination keeps its own Navigator and state while hidden, and the shell shows several panes at
once (ADR-0059); URL-addressed routing does not model that.

## Sheet and component kit

- **AppSheet** (`app/lib/ui/common/sheets/app_sheet.dart`) is the shared sheet surface.
  `showAppSheet<T>(context, builder:, showsNavigation:, onRouteCreated:)` pushes
  on the root Navigator, returns the popped result and exposes the exact route through its optional
  callback. `AppSheetRoute` resolves `AppSheetPresentation.phone`, `open` or `desktop` from
  `LayoutModeScope`, falling back to phone, retains it, publishes it through `AppSheetAlertSlot` and reads it for its barrier. The page
  computes docked bounds from its own `MediaQuery` through `resolvePaneGeometry`, so the
  shell supplies no geometry.
  Every sheet height is kept at zero or above, because iOS can briefly report a keyboard inset taller
  than the window. The next inset restores the sheet (`app_sheet_keyboard_test.dart`).
  The route also treats a keyboard inset below zero as zero: the iOS engine passes on the raw value of
  the keyboard's spring animation, which can swing past its end, and `Padding` rejects a negative value.
  Open and desktop always dock in the right column, whether or not a detail is showing. Phone
  remains a bottom sheet. Docked surfaces use a transparent, dismissible full-window barrier;
  phone sheets dim the window. No centered desktop dialog exists for AppSheets; the shared
  confirmation dialogs are not AppSheets and stay centered. Docked desktop fills its safe right
  column and height, with no dialog cap, grab handle or rail reserve. Its presentation remains
  `desktop`, so Add input and picker content retain desktop behavior. Open standard sheets reserve 82 dp of right content space; the form variant leaves
  that clearance outside its surface and uses a 10 dp content inset. A phone sheet covers the shell's tab bar and its content respects the bottom safe area.
  The route keeps stable placement ancestry around the caller's keyed subtree through live resize.
  The phone height cap defaults to 0.66 of the available height; callers may set
  `phoneMaxHeightFraction`. Add grows the phone cap to 1.0 while the pad is visible or the
  keyboard inset is positive.
  `SheetPinnedLayout` pins header, footer and input when they fit; otherwise the outer scroller
  keeps the whole sheet reachable. The route clears the keyboard and docked placement consumes
  safe insets once. (`app/lib/ui/common/sheets/app_sheet_route.dart`,
  `app/lib/ui/common/sheets/sheet_pinned_layout.dart`)
- **Route-owned sheet occupancy** - one container-local Riverpod
  `sheetOccupancyProvider` holds immutable `SheetOccupancy` state. `AppSheetRoute.install`
  finds the container through its nearest `UncontrolledProviderScope`, registers the route and
  releases it at `route.completed`, retaining occupancy through exit. A created route reserves
  nothing before installation. Registration is a no-op when a bare MaterialApp has no provider
  scope, preserving explicit sheet presentation.
  Each route records its actual predecessor through `didChangePrevious`, which the Navigator
  announces after a push, and `nearestNonSheetPredecessor` skips nested AppSheets. No observer or
  foreground-page classification exists. (`app/lib/ui/common/sheets/app_sheet_route.dart`)
  The state exposes installed/exiting occupancy and shell coverage, which `isCovered` derives from
  the shell's own route. `WindowPaneScope` watches `hasSheets` and `isCovered` through `select`,
  `AppShell` watches `suppressesNavigation` in open mode only, and `BudgetsFlow` listens with `listenManual`. The notifier
  publishes state from a frame callback, coalesced, because registration happens during the
  Navigator flush. Restoration follows the next build, allowing a completion continuation to install the
  next sheet first. The shell derives open-rail suppression
  from installed routes' `showsNavigation`; those routes draw the rail overlay from
  `SheetNavigationScope`. Phone
  keeps its tab bar mounted and sheets cover it. Desktop keeps one sidebar beneath the modal barrier, so tapping it dismisses the sheet
  without selecting a destination. (`app/lib/ui/common/sheets/sheet_occupancy.dart`,
  `app/lib/ui/shell/app_shell.dart`, `app/lib/ui/common/layout/window_pane_scope.dart`,
  `app/lib/ui/common/layout/pane_host.dart`)
  Sheets dismiss through their mounted route context or captured exact route. A Flow's
  `navigatorContext` can refer to a different Navigator. Budgets ships this exact-route session
  pattern: `_FormSession` and `_EditSession` in `budgets_flow.dart` each hold a shared `SheetSession`
  that captures the sheet's `AppSheetRoute` through `onRouteCreated`, dismisses it with `pop` when
  current or `removeRoute` when covered, and ends at `route.completed`. Plans' edit session uses the
  same `SheetSession`. The Edit flow installs its next surface from the action
  sheet's pop-result continuation, before that route's `completed` fires, so sheet occupancy stays
  continuous. Retirement removes the route after the frame ends.
  No timer or captured pane owner is involved. See [budgets.md](budgets.md).
- **Add form surface** - `AppSheetVariant.form` is used by the Add and Edit entry loading and loaded forms.
  Its surface is `SpendWiseColors.base` in both brightnesses, with the field rows grouped in
  `FormSectionCard` surface cards as in the Edit entry pane; the top border and shadow apply to
  the form variant in both brightnesses. Desktop form chrome docks in the right column with
  no grab handle. Standard sheets retain their existing chrome. Phone Add enables
  `dragToDismiss`; `SheetDismissPhysics` shares drag displacement between the body and enclosing
  sheet scrollers, so handle/header drags and body drags at minimum scroll offset move the sheet.
  `SheetDragDismiss` dismisses above 25% displacement or 700 dp/s downward velocity and otherwise
  springs back, immediately under reduced motion. Input focus, pad animation and Add header
  actions belong to the entry form, described in [transactions-ui.md](transactions-ui.md).
  (`app/lib/ui/common/sheets/app_sheet.dart`, `sheet_drag_dismiss.dart`,
  `app/lib/ui/transactions/entry/new_entry_chrome.dart`, `new_entry_form.dart`)
- **Sheet dismissal** - every bottom sheet dismisses by dragging down (phone, `dragToDismiss`) and
  by tapping outside, and carries no Cancel button; header actions only apply a choice (Done,
  Today, Save). `AppPickerSheet` enables `dragToDismiss` for the Add pickers. This deliberately
  differs from the approved reference frames, which draw Cancel. Dialogs (delete and purge
  confirmations) keep their Cancel. (`app/lib/ui/common/pickers/app_picker_sheet.dart`)
- **Sheet alerts** - the `AppSheet` surface owns no Riverpod state. `AppSheetRoute` owns
  alert and action `ValueNotifier`s plus the resolved presentation and docking state, exposed
  through `AppSheetAlertSlot`; `AppSheet` publishes alerts post-frame and the route disposes
  the notifiers. The route renders `SheetAlert` outside the sheet, so errors
  and warnings never change sheet height. A View passes its ViewModel's alert
  and callback down. A standalone `AppSheet` needs the route slot with an
  explicit presentation to display anything; a missing slot is a caller error
  reported as a `FlutterError`, never a width or platform fallback. The banner
  is a live region; its action appears only with both a label and callback.
  (`app/lib/ui/common/sheets/app_sheet.dart`, `app/lib/ui/common/sheets/sheet_alert.dart`)
- **Actions** (`app/lib/ui/common/buttons/app_buttons.dart`): `PrimaryButton` is filled, with
  `destructive: true` using error/on-action tokens; `SecondaryButton` defaults to text,
  uses the control outline when `outlined: true`, and with `destructive: true` draws a full-height text
  button in the error colour. A null callback disables either button.
- **Surfaces** (`app/lib/ui/common/`): `Tray`, `MedallionRow`, `SummaryBand` (signed amounts
  coloured through `AmountStyle`), `SegmentedControl`, `CompactLabelledFab` with `FabReserveSpace`,
  `NoticeCard`, `EmptyState` (built on `IconMedallion.empty`; the daily list, the recycle bin, Plans,
  Budgets and Trends use it), `LoadingTrays` and `ErrorSection` with an optional filled retry.
  `Tray` exposes the static `shape` and `fillColor` helpers (used by `FormSectionCard`), a
  `crossAxisAlignment` parameter, and a `TrayHeader` with `stacked` (trailing below the title) and
  `bottomPadding` options. `LoadErrorView.box` is the compact error box in the error colours, with an
  optional title and optional retry; `ErrorSection`, the Overview rows, Trends and the category detail
  use it.
- **Selection** - `SegmentedControl` and the selectable charts report choices through
  callbacks; the caller supplies the selected value/index on rebuild. `MonthBarChart` (baseline, `MonthBars` and the month axis cells, used by `TrendsChart`,
  `BudgetDetailChart`, the Overview Spending over time card and the Trends Savings rate and Day-of-week
  pattern tiles) and `DonutChart` use `selectedMark` fill with no selection stroke. Gap and blank
  months draw no bar, selected or not. `MonthBarChart` and `MonthBars` take a named parameter
  `marksIncomplete` (default false). When it is true, an incomplete month draws with the incomplete
  colour, while a selected bar still uses the `selectedMark` fill; when it is false, incomplete
  months draw like any value month. Only the Trends Savings rate tile (`TrendsSavingsRateCard` in
  `app/lib/ui/stats/trends/trends_savings_rate_card.dart`) opts in. Tapping an axis
  cell selects its month even when it has no bar. Omitting `onSelect` makes `MonthBarChart` static: its axis cells take no tap and carry plain label semantics. A static chart still draws a `selectedIndex` bar in the `selectedMark` fill, as the Savings rate and Day-of-week pattern tiles do, while the Overview Spending over time card draws no selection (`app/lib/ui/common/charts/month_bar_chart.dart`). `MonthBarChart` optionally draws a dashed limit line,
  the only difference between the budget chart and the Trends chart. (`app/lib/ui/common/inputs/segmented_control.dart`,
  `app/lib/ui/common/charts/month_bar_chart.dart`, `app/lib/ui/common/charts/month_bars.dart`, `app/lib/ui/common/charts/donut_chart.dart`)
- **CategoryMap** (`app/lib/ui/common/charts/category_map.dart`) uses pure squarified
  `layoutCategoryMap`; returned rectangles and selection callbacks preserve input indices
  despite sorting for layout. Labels pair the category name with its share, never a bare
  number; labels that fail the text-scaled fit check move beside the map and select the
  category when `onSelect` is supplied. In-block label text colour is `foregroundOn` of the
  block's actual fill, so a selected block (`selectedMark` fill) and an unselected one each get a
  readable label (`app/lib/ui/common/charts/category_map/category_map_block.dart`).
- **Category palette** (`app/lib/ui/theme/category_palette.dart`) - `CategoryPalette.resolve`
  takes `savedHex`, `rank`, the `ChartColours` mode and the active `SpendWiseColors`, and returns
  one chart colour. `categoryColours`: the six seeded saved hexes map to theme marks (`0xFF34C759`
  groceries, `0xFFFF9500` dining, `0xFF5856D6` transport, `0xFF007AFF` salary, `0xFF30D158`
  supermarket, `0xFF63E6BE` freshMarket); any other hex keeps its hue and saturation with
  lightness clamped to a light or dark band chosen from the surface brightness; null uses the gray
  fallback. `themeShades`: an sRGB `Color.lerp` ramp from `action` to `surface` at eight weights
  (0 to 1/2), indexed by rank modulo eight. `contrasting`: a fixed list of eight theme marks
  (groceries, supermarket, freshMarket, dining, transport, salary, fitness, housing) indexed by
  rank modulo eight. `selectedMark` is never a category colour.
  `WeekStrip` leaves future days blank and draws dashed stubs for past empty days.
  (`app/lib/ui/common/charts/week_strip.dart`)
- **Sheet checks** - `app/test/support/sheet_contract.dart` provides route pumping
  with an explicit presentation, cap checks for every drawn phone sheet, and an
  assertion that the alert sits outside the sheet subtree.
- **Shared fixtures** - `app/test/support/` holds `ledger_fixtures.dart` (`testAccount`,
  `testCategory`, `testEntry`), `boot_ready.dart` (`readyPhase`) and `row_tap.dart` (`tapRow`). A test file may keep a thin
  local wrapper over them for file-specific defaults.

## Gotchas and invariants

- "The View never decides what an input means" is a documented convention reviewed like any other
  convention violation, not tool-enforced.
- The `updateState()` dispose guard is what a picker callback needs when its result arrives after the
  sheet that launched it is gone. (`ledger_backed_notifier.dart`)
- A `double` in the domain is a defect; the UI formatting layer uses `Decimal` via the format
  helpers.
- `app/lib/ui/common/sheets/sheet_session.dart`: a non-current sheet route sits under a picker, so `pop()` would close the picker instead. The removal waits for the frame end so it never runs inside a provider notification or tree finalization. `plan_form.dart` waits for the frame end for the same reason.
- `app/lib/ui/common/sheets/sheet_pinned_layout.dart`: top and bottom stay pinned while only the body scrolls. When top and bottom alone exceed `maxHeight`, the body takes its natural height so the enclosing scroll view scrolls the whole sheet and every control stays reachable.
- `app/lib/ui/common/sheets/app_sheet.dart`: the slivers are the sheet's only body scroller, so a lazy or reorderable list needs no `shrinkWrap`.
- `app/lib/ui/common/base/section_state.dart`: a failed read wins over any value, so a section never renders stale data beside its error. A section is ready only when every read is ready and current at the ledger revision. Each section is judged on its own, so sections may briefly show different revisions. A current value that fails `isValid` answered the wrong window or period, so the section is failed rather than loading.
- `app/lib/ui/common/base/step_channel.dart`: the subscription keeps an autoDispose notifier alive. Closing the result ends both the notifier and the channel listener.
- `app/lib/ui/accounts/money_navigation.dart`: accepting the first route reads the top route without popping anything.

## Requirements

- A View imports neither `package:domain/` nor persistence and depends on its ViewModel's abstract
  interface.
- One ViewModel per View; screens that load data use `AsyncNotifier<ViewState>`.
- A Flow owns one feature folder's nested navigator scoped with a local `GlobalKey`; the View never
  navigates.
- `Step` is sealed plain data on a fire-and-forget `StepChannel`; nothing is stored or cleared.
- ViewModels backed by `Ledger` use the `LedgerBackedNotifier` mixin. (`ledger_backed_notifier.dart`)

Sheet forms (account, source edit, category, plan) and the edit-entry host consume their Steps through the
`StepListeningState` mixin (`app/lib/ui/common/base/step_listening_state.dart`): it listens to the
form notifier's `StepChannel` with `listenToSteps` and passes each Step to `handleStep`. `showPickerAppSheet` (`app/lib/ui/common/pickers/app_picker_sheet.dart`)
takes an optional `onRouteCreated` callback that receives the new `AppSheetRoute<T>`, which callers use
to track the picker route.
