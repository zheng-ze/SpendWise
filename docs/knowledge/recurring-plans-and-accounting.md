# Recurring Plans & Accounting

Last reconciled: 2027-01-01

The pure-domain plan and accounting logic in `packages/domain/lib/src/plans/` and
`packages/domain/lib/src/accounting.dart`, plus the plan mutators on `LedgerState`. Plans expand
into real entries as their due dates arrive; accounting derives balances, net worth, and analysis
classification from the entry log as pure static functions.

## Key files

- `packages/domain/lib/src/plans/recurring_plan.dart`,
  `packages/domain/lib/src/entries/entry_template.dart`,
  `plan_scheduling.dart`, `occurrence_id.dart`, `plan_resolution.dart`, `plan_failure.dart` - plan
  types, occurrence math, deterministic IDs, and resolution.
- `packages/domain/lib/src/plans/plan_sweep.dart` - `sweepPlan`, the per-plan resolution loop, and
  `PlanOutcome`. `ledger_state/mutators/ledger_state_plan_resolution.dart` applies it to
  `LedgerState`. Both have a Lean model in `proofs/SpendWise/PlanSweep/`.
- `packages/domain/lib/src/plans/plan_generated_entries.dart` - `planGeneratedEntryIDs`, exported from
  `domain.dart`, which recognises the entries that plans made.
- `packages/domain/lib/src/accounting.dart` - `balance`, `accountTotal`, `netWorth`, `applies`,
  `resolveCategory`, `includedInAnalysis`, and `totals`. `accounting/net_worth.dart` holds `NetWorth`.
- `packages/analysis/lib/read_models/classification.dart` - `analysisItems`, `classify`, `rollUp` and
  `mainBucketID`. `analysis_item.dart`, `analysis_item_list.dart`, `synthetic_buckets.dart` and
  `card_statement.dart` hold the analysis value types and the pure card-statement query.
- `packages/domain/lib/src/accounts/account_type.dart` - `AccountType.countsAsSpendable`, the type rule
  behind the spendable set.
- `packages/domain/lib/src/accounting/spendable_accounts.dart` - `spendableAccountIDs`, exported from
  `domain.dart`.
- `packages/analysis/lib/read_models/plan_outlook.dart` (internal helpers), `plans_cash_flow.dart`, `plans_cash_flow_computation.dart` - the Plans
  cash flow query, its value types (`PlansCashFlow`, `CashFlowPoint`, `CashFlowOccurrence`), and the
  helpers it uses.
- `packages/analysis/lib/read_models/first_record_month.dart` - `firstRecordMonth`, exported from
  `domain.dart`: the UTC first day of the month holding the earliest entry in `ledger.entries`, or null
  for an empty ledger.
- `packages/analysis/lib/read_models/net_worth_series.dart`, `net_worth_series_computation.dart` - the
  `netWorthSeries` query and its value types (`NetWorthSeries`, `NetWorthPoint`, `NetWorthChange`).
- `packages/analysis/lib/read_models/subscriptions.dart`,
  `subscriptions_computation.dart` - the Subscriptions query and its value types.
- `packages/analysis/lib/read_models/safe_to_spend.dart`, `safe_to_spend_computation.dart` - the Safe to
  spend query and its value type.
- `packages/domain/lib/src/ledger_state/mutators/ledger_state_plans.dart` - the plan mutators on `LedgerState`.
- `packages/domain/lib/src/time/calendar_day.dart`, `date_range.dart`, `year_month.dart` - date
  helpers, including the month-clamp function.
- `packages/domain/lib/src/time/calendar_month.dart` - the single owner of `startOfMonthUtc`,
  `daysInMonth` and `monthWindow` (half-open `[1st, next 1st)`), exported by `domain.dart`. They read
  the input's own year and month and ignore the day and time of day; there is no `toUtc` and no
  `startOfDayUtc`. The app and the analysis code use them instead of local copies.
  `DateRange.contains` compares instants, so a local `DateTime` near a month boundary can fall
  outside the window of its own month, and callers pass UTC dates. The Lean model and theorems for
  `monthWindow` are in `proofs/` and cover UTC instants only; see `proofs/README.md`.

## Module interactions

`Ledger.resolvePlans(now)` runs `state.resolvePlans(now)` inside `mutate`, commits the successes and
drops the failures (`app/lib/ledger/ledger.dart`; [ledger-runtime.md](ledger-runtime.md)). The Plans
list derives its needs-attention notices from `LedgerState.blockedPlans` instead. Overview is a second
consumer of the same result: its plan notice summarizes the blocked plans that the user has not
dismissed there (`overview-ui.md`).
`AnalysisCache` caches `analysisItems` for analysis consumers, including Budgets and
the retained Category Detail implementation, avoiding a full-ledger scan per frame. Accounting is
pure and reads `LedgerState`; it never mutates it.

## RecurringPlan

A `RecurringPlan` is an `EntryTemplate` plus a `RecurrenceFrequency`, an `anchor`, an optional
`endDate`, and a forward-only `lastResolvedDate` cursor (`plans/recurring_plan.dart`).

**Occurrence generation** computes the k-th occurrence from the anchor, never by stepping from the
previous one (`anchor + step(k)`), so the day recovers after a short month. `occurrences(after:upTo:)`
is strictly-after on `after` and inclusive on `upTo` and `endDate`; `nextOccurrence(onOrAfter:)` is
on-or-after and used by the UI, not resolution. Both apply `startOfDayUtc` to their arguments, so a
reference at any time of an occurrence day includes that day. `proofs/` holds the Lean model and the
proof that neither skips an occurrence.

**Month-end clamping** - Dart's `DateTime` silently rolls Feb 31 over to March, so stepped dates
use `_addMonths` through `RecurrenceFrequency.stepFrom` (`plan_scheduling.dart`). Card cuts use
`shiftMonthThenClampDayUtc` (`time/calendar_day.dart`), which clamps through `daysInMonth`.
`_addMonths` stays separate because it keeps the time of day and the UTC or local flag. The full matrix
(Jan 31 → Feb 28/29, 30-day months, year rollover, leap-day yearly) is required.

**OccurrenceID** - `OccurrenceID.make(planID, occurrenceDay)` in `occurrence_id.dart` computes a
deterministic UUIDv5 over the plan id and the occurrence's UTC calendar day, so resolving
the same (plan, day) always mints the same entry id. Namespace `8b9e0c42-5f3a-4d71-9c2e-1a6b7f0d3e85`, plan id rendered **lowercase** via
`normalizedID(planID)` in the name - the project-wide rule is lowercase. Seconds since
2001-01-01T00:00:00Z (Apple reference date). No calendar parameter: UTC is baked in via
`startOfDayUtc`. An occurrence instant's day-boundary normalization, not its time, determines the
id. A pinned test fixes the id for a given plan id and UTC day and pins the case-insensitive
plan-id match and the time-of-day collapse (local vs UTC, any time of day) to the same id.

**`resolvePlans(now)`** (`ledger_state_plan_resolution.dart`) iterates plans in sorted-id order. For each
plan it computes `occurrences(after: lastResolvedDate, upTo: now)`, builds each entry via
`makeEntry`, skips silently if that id exists in `entries` or `binnedEntries`, runs full entry validation
(`_validated`), stores on success, and appends a `PlanFailure` on error while continuing. The cursor
**stops at the first failure**: it advances to the last successfully-materialized or already-present
occurrence before that failure, then still attempts later dates. A failed occurrence is recorded in
`failures` and retried on a later sweep. The plan is retired (removed + `DeletePlan`) if exhausted, else
upserted if due, else left alone. A `PlanResolution` carries both `changes` and `failures`.

The per-plan loop is `sweepPlan` (`packages/domain/lib/src/plans/plan_sweep.dart`), which takes an
"is recorded" check and a `record` step and returns the failures and a `PlanOutcome`. `proofs/` holds
its Lean model and the theorems: no occurrence is added twice; one accepting call records every
occurrence due after the starting cursor; a plan retires only when those are recorded; and with the
same validation answers, call timing does not change the entries. `_validated`
(`ledger_state_entry_validation.dart`) never reads the entry date, so through `LedgerState` a plan's
unrecorded occurrences all pass or all fail in one call.

`isExhausted` compares the calendar day of `asOf` with `endDate`, as `occurrences` does, so a
`DateTime` with a time of day gives the same answer as its day. The app passes UTC days
(`app/lib/boot/app_boot_provider.dart`, `todayProvider` in `app/lib/boot/clock_providers.dart`).

**`blockedPlans({required today})`** (`ledger_state_plan_attention.dart`) returns a `List<BlockedPlan>`
in plan-id order (`packages/domain/lib/src/plans/blocked_plan.dart`: `planID`, `firstMissed`,
`missedCount`, `cause`, `referenceID`, `restoreID`). A plan is blocked when it has a due occurrence on
or before today that is neither an entry nor a binned entry and fails entry validation. The result is
derived and never stored, and a valid but unswept plan is not blocked. `PlanBlockCause` is
`zeroAmount`, `categoryInBin`, `categoryUnavailable`, `categoryKindMismatch`, `holderInBin` or
`holderUnavailable`; the cause, `firstMissed` and `referenceID` come from the first failing
occurrence. Only the `archived` lifecycle counts as "in the bin". `restoreID` is the archived parent
category or owning account when one is archived, else the row itself, so one restore unblocks the
plan. Purged or unknown references, a kind mismatch and a zero amount are reachable only through old
data.

**Template note** - `EntryTemplate.note` is an optional trimmed string carried on the
recurring plan (`packages/domain/lib/src/entries/entry_template.dart`). `makeEntry` forwards it
into every newly generated occurrence, so a repeating entry saved with a note stamps each
occurrence with it. An accepted whole-plan replacement without a note clears the stored value;
existing occurrences keep their own independently stored `Entry.note` and are never rewritten.
Changing a template note affects only subsequently generated occurrences. The note never affects
occurrence timing, deterministic ids, plan validation or accounting. Plan edits that rebuild the
template preserve the latest persisted note. Source:
`packages/domain/test/entries/entry_template_note_test.dart` - all groups;
`app/test/ui/plans/plan_form/plan_form_view_model_test.dart` - template-note preservation.

The resolve cursor stops at the first failure because a later cursor would skip the failed
occurrence's retry; replaying a stale window yields the same result.

**Plan validation** (`addPlan`/`updatePlan` → `_validatePlan` in `ledger_state_plans.dart`)
**hoists** the category-kind check to write time: `CategoryKindMismatch` when the template implies a
kind the category does not have, or a transfer names any category. It also throws `UnknownHolder` /
`InactiveReference` for holders, `UnknownCategory` / `InactiveReference` for the category, and
`ExhaustedPlan` when `endDate` is before the anchor or the cursor (`lastResolvedDate`) has reached
the `endDate`. Zero amount and self-transfer are **not** checked here - those surface later as
`PlanFailure`s at resolve time.

`updatePlan` additionally throws `StaleResolutionCursor` when the anchor or frequency changes and
anything has already resolved (`stored.lastResolvedDate.isAfter(stored.anchor)`), because shifting
the schedule would re-mint entries with no cursor that avoids it.

**Cascade** - `deleteAccount` hard-removes every plan touching the account or its pockets via
`removePlansReferencing`. `deletePocket` and `deleteCategory` do not remove referencing plans; the
plan survives and its next resolution emits `PlanFailure(inactiveReference)` per due occurrence.

## Accounting

All pure static functions; money is `Decimal`; balances are derived from the supplied entries,
never stored. `netWorth` and `analysisItems` read the active `LedgerState.entries` map, so binned
entries contribute to neither (`accounting.dart`: `netWorth`; `classification.dart`: `analysisItems`).

- **`applies(entry, sourceIDs)`** - a transfer counts only when both endpoints are in the existence
  set (every `moneySources` key, including archived/referenceOnly). A tombstoned holder un-applies
  a transfer to its survivor.
- **`balance`**, **`accountTotal`** (own balance plus active-pocket balances), **`netWorth`**
  (splits asset/liability by sign, not type; pockets roll into the parent; archived and
  `includeInNetWorth == false` accounts are skipped). `netWorth(ledger, {before})` counts only entries
  dated strictly before `startOfDayUtc(before)`; with no `before` it counts every active entry. The
  account set is always the current one, so the cutoff changes the entries, not the accounts.
- **`analysisItems`** - one gated pass classifying each entry; consumers filter cheaply.
- **`classify`** - transfers emit zero, one, or two items depending on each endpoint's
  `incomingTransfersAsExpenses` flag (symmetric); income/expense resolve to a sealed
  `CategoryResolution` (`Excluded` / `Uncategorized` / `InCategory`), keep the absolute amount, and
  tag kind by the stored signed amount.

**Category resolution** order: null category → Uncategorized; category absent from the map →
Uncategorized; category or parent `includeInAnalysis == false` → Excluded; otherwise InCategory. An
archived category still buckets under its id.

**Roll-up** folds child spend into the parent main bucket; Uncategorized forms its own `null`
bucket. Filtering and totals use half-open `[start, end)` windows - a sanctioned deviation from
Swift's inclusive interval, which could double-count an entry on a month boundary.

**Treat-as-expense buckets** - a transfer into a flagged holder uses
`syntheticTransferExpenseBucketID` for the destination account type; a pocket uses its owning
account type. A flagged source emits an income item with `bucketID: null`
(`classification.dart`: `classify`, `_destinationAccountType`; `synthetic_buckets.dart`, both under
`packages/analysis/lib/read_models/`).

## Net worth series

`netWorthSeries({ledger, today})` returns `NetWorthSeries(points, change)`
(`analysis/net_worth_series_computation.dart`; `net_worth_series_test.dart`).

- **Months.** A point exists only for a valued month: from `firstRecordMonth` through the current month,
  within the 12 months ending at `today`. A ledger with no entries, or whose first record month is after
  the current month, gives empty `points` and a null `change`.
- **Value.** Each point is asset minus liability from `Accounting.netWorth(before:)` with the current
  account set. A past month is cut at the first day of the next month; the current month includes
  entries up to and including `today`.
- **Change.** With 2 or more points, `change.amount` is the last value minus the first. `change.percent`
  is set only when the first value is above zero, rounded to one decimal place half away from zero;
  otherwise it is null. With fewer than 2 points `change` is null.
- **First record month.** `firstRecordMonth` reads `ledger.entries`, which holds only active entries, so
  it needs no lifecycle guard. It counts entries of every kind, including system entries and entries
  excluded from analysis (`analysis/first_record_month.dart`; `first_record_month_test.dart`).

## Read-only plan projection

The shared app-layer `AnalysisQueries` service owns upcoming and calendar reads. Its helpers and
result types stay under `packages/analysis/lib/`. The domain additions to the shared analysis service
are `CardStatement` and `cardStatement`
(`packages/analysis/lib/read_models/card_statement.dart`) and the public
`LedgerView.resolvedEntryOrNull`
(`packages/domain/lib/src/ledger_state/mutators/ledger_state_entry_validation.dart`); everything else lives in
`app/lib/ledger/analysis_queries.dart` and `packages/analysis/lib/`.

`upcomingPlanOccurrences` starts strictly after `lastResolvedDate`, bounded by today and the
requested `[start, end)` window. It delegates anchor-based generation and end-date clamping to
`RecurringPlan.occurrences`, so a cursor before the anchor can project the anchor and a cursor
ahead of today suppresses earlier dates. Any deterministic `OccurrenceID` already present in
`ledger.entries` or `ledger.binnedEntries` suppresses the projection. It validates each
made entry through `LedgerView.resolvedEntryOrNull`
(`packages/domain/lib/src/ledger_state/mutators/ledger_state_entry_validation.dart`) and skips occurrences that
resolution would reject: zero amount, inactive or unknown holder or category, and kind mismatch.
A negative-amount transfer is projected with the swapped endpoints and positive amount that
resolution stores, because `resolvedEntryOrNull` applies the swap through `_validated`. It constructs
temporary entry records from the resolved entries without inserting entries, advancing cursors, or
resolving plans.
Upcoming and calendar share this helper (`packages/analysis/lib/summaries/upcoming.dart`,
`packages/analysis/lib/summaries/calendar.dart`; `packages/analysis/test/ledger_view_queries_test.dart`:
`upcomingMergesKindsWithTieOrderAndCursorRules`, `calendarMarksRecordedAndPlannedDays`,
`negativeTransferPlanProjectsAsResolved`, `unresolvablePlansAreAbsentFromUpcomingAndCalendar`;
`packages/domain/test/ledger_state/ledger_state_plans_test.dart`: the group `negative-amount transfer plan normalization`, whose test `a resolved
negative-amount transfer plan stores swapped endpoints and a positive amount` asserts resolution
stores the swapped endpoints and positive amount, and whose nested group `resolvedEntryOrNull`
includes `returns the normalized entry without mutating state`, asserting the same swap and amount
without changing `state.entries`).

`registerDays` provides the shared app-layer seam for History day groups and calendar
selected-day totals.
Its `registerTotals` calls `Accounting.totals`, which applies entry-level analysis gates while
retaining excluded-category amounts. `classify` excludes those categories, so register
and analysis totals intentionally differ (`packages/analysis/lib/summaries/register.dart`,
`packages/domain/lib/src/accounting.dart`; `packages/analysis/test/ledger_view_queries_test.dart`:
`registerPreservesDaySectionsAccounting`).

### Plans outlook

`plansCashFlow({ledger, today})` is a pure domain query exported by
`packages/domain/lib/domain.dart`. It reads `LedgerState` without mutation and returns a
`PlansCashFlow` with `days`, `end`, `lowest` and `occurrences`
(`packages/analysis/lib/read_models/plans_cash_flow_computation.dart`: `plansCashFlow`;
`plans_cash_flow.dart`: `PlansCashFlow`, `CashFlowPoint`, `CashFlowOccurrence`).

- `days` holds 31 `CashFlowPoint`s, one per day from `today` through `today + 30 days`, where
  `today` goes through `startOfDayUtc`. `end` is the last point. `lowest` is the point with the
  smallest balance; a strict `<` scan in date order makes the earliest day win ties
  (`plansCashFlow`).
- The spendable set is derived from the ledger alone, so the query takes no account parameter. It
  holds the IDs of active accounts whose type has `AccountType.countsAsSpendable` (`accounting/spendable_accounts.dart`:
  `spendableAccountIDs`, exported from `domain.dart`). Cash, checking, savings and prepaid count. Card,
  investment, insurance, other, loan and overdraft do not. Pockets are not accounts, so they never
  count, and inactive accounts are excluded. `plansCashFlow` and `safeToSpend` each call it, so they
  cannot disagree about the set. The Overview Safe to spend card shows its no-account state when the
  set is empty (`overview-ui.md`).
- The start balance is booked: the sum of `Accounting.balance` over the spendable set, using entries
  dated before `today + 1 day`, with every `moneySources` key as the existence set. Dated-ahead
  entries do not move it, and pockets do not count because `Accounting.balance` excludes them
  (`plan_outlook.dart`: `bookedSpendableBalance`).
- Occurrences mirror `upcomingPlanOccurrences`. Each plan projects
  `occurrences(after: max(lastResolvedDate, today - 1 day), upTo: today + 30 days)`. An occurrence is
  skipped when its `OccurrenceID` is in `entries` or `binnedEntries`, or when
  `LedgerView.resolvedEntryOrNull` rejects the made entry. The resolved entry is used, so a
  negative-amount transfer projects with swapped endpoints (`plan_outlook.dart`:
  `projectedOccurrences`).
- The net effect of an occurrence on the spendable set: a non-transfer contributes its signed
  `amount` when its source is in the set, else 0. A transfer contributes the amount in when only
  the destination is in the set, minus the amount when only the source is in the set, and 0 when both
  are in the set or neither is. A card-sourced plan therefore contributes 0, and a repayment from a
  spendable account to a card moves the line down (`plan_outlook.dart`: `spendableEffect`).
- Effects accumulate per date and add to the running balance from the booked start, so each point is
  the start balance plus every effect dated on or before that day (`plansCashFlow`). Contract
  examples live in `packages/analysis/test/read_models/plans_cash_flow_test.dart`, and the seed parity
  checks in `app/test/ledger/plans_outlook_seed_test.dart`.
- `occurrences` lists one `CashFlowOccurrence` per projected occurrence, built from the same
  `projectedOccurrences` call as the line. Each carries `planID` (through `normalizedID`), `date`
  (through `startOfDayUtc`), the resolved `entry`, and `effect`, the same `spendableEffect` value that
  moves the line, so the list and the chart cannot disagree. The list is unmodifiable and ordered by
  date, then entry name, then plan ID. `ProjectedOccurrence` carries the `planID` that feeds it
  (`plans_cash_flow_computation.dart`: `_byDateNamePlan`; `plan_outlook.dart`: `ProjectedOccurrence`).
- `subscriptions({ledger, today})` returns `Subscriptions` with `plans`, `monthlyTotal`,
  `nextCharges` and the `planCount` getter (`subscriptions_computation.dart`: `subscriptions`;
  `subscriptions.dart`: `Subscriptions`, `SubscriptionPlan`, `UpcomingCharge`). It takes no spendable
  set, so card-sourced plans are listed.
- A plan is listed when its template is not a transfer, its amount is negative, and it has a next
  occurrence. Income, transfer, ended and blocked plans are excluded. Listed plans are ordered by
  next charge date, then name, then plan ID (`subscriptions_computation.dart`: `_listedOrNull`,
  `_byNextDateNameID`).
- The monthly amount per plan scales the charge magnitude by frequency: weekly 52/12, biweekly
  26/12, monthly 1, quarterly 1/3, yearly 1/12. The value is an exact rational rounded once, to
  cents, half away from zero, which is half-up because magnitudes are positive. It uses `Decimal`
  arithmetic without a `package:rational` import (`subscriptions_computation.dart`:
  `_monthlyAmount`). `monthlyTotal` is the sum of the rounded per-plan values, not a rounding of the
  exact sum.
- `nextCharges` holds the two earliest charges across listed plans, ordered by date, then name,
  then plan ID. Each listed plan supplies up to two charges, so one plan can supply both. The amount
  is the charge magnitude, the negated template amount (`subscriptions_computation.dart`:
  `_chargeOrder`).
- The next-occurrence helper `nextProjectedOccurrences` in `plan_outlook.dart` starts at
  `max(today, lastResolvedDate + 1 day)` and steps with `nextOccurrence(onOrAfter:)`. It skips IDs
  already in `entries` or `binnedEntries`, and stops at the first candidate that
  `LedgerView.resolvedEntryOrNull` rejects, because validity does not depend on the date. It shares
  the minted check and resolution with `projectedOccurrences`. Contract examples live in
  `packages/analysis/test/read_models/subscriptions_test.dart`, and the seed parity checks in
  `app/test/ledger/plans_outlook_seed_test.dart`.
- `safeToSpend({ledger, today})` returns `SafeToSpend` with `spendableBalance`,
  `cardsOwed`, `plannedOutflows`, `window`, `incomeAnchor` and `amount`
  (`safe_to_spend_computation.dart`: `safeToSpend`; `safe_to_spend.dart`: `SafeToSpend`). It uses the
  same spendable set (`spendableAccountIDs`) and booked balance as the cash flow. `amount` is
  `spendableBalance - cardsOwed - plannedOutflows` and is not clamped, so it can be negative.
- Cards owed sums, over every active card account, `max(0, -Accounting.accountTotal)` computed from all
  active entries and active pockets (`safe_to_spend_computation.dart`: `_cardsOwed`). There is no date
  cutoff, so dated-ahead charges and card pockets count, a card in credit contributes 0 without
  offsetting another card, and a binned card is ignored. A card counts whether or not its ID is in the
  spendable set. It is the same figure as the payable on the Accounts surface.
- The income anchor is the earliest next occurrence, from `nextProjectedOccurrences` with a count of
  one, across plans whose template is not a transfer, has an amount above zero and has its source in
  the spendable set. No name or category is matched. The window is `[today, anchor)` and is empty when
  the anchor is today. Without an anchor the window is `[today, today + 31 days)`, the same span as the
  cash flow (`safe_to_spend_computation.dart`: `_incomeAnchor`, `_isSpendableIncome`).
- Planned outflows sum `plannedOutflow` over the occurrences of `projectedOccurrences` inside the
  window, using the window's last day as `upTo` and never asking for a negative range
  (`safe_to_spend_computation.dart`: `_plannedOutflows`; `plan_outlook.dart`: `plannedOutflow`). A
  non-transfer expense whose source is in the spendable set or is an active card counts its absolute
  amount, so card-sourced plans count here although they do not move the cash flow. An inflow adds
  nothing. A transfer with one endpoint in the spendable set and the other an active card counts 0,
  because cards owed already covers it, whereas the cash flow keeps the literal net effect. Any other
  transfer counts the outflow part of `spendableEffect`: a transfer to a pocket or a non-spendable
  account is an outflow, an incoming transfer adds nothing, and a transfer within the set counts 0.
  Contract examples live in `packages/analysis/test/read_models/safe_to_spend_test.dart`, and the seed
  figures and parity with Coming up and the cash flow step day in
  `app/test/ledger/plans_outlook_seed_test.dart`.

## Card statements

`cardStatement(ledger:, accountID:, today:)` is a pure domain query exported with `CardStatement`
by `packages/domain/lib/domain.dart`. It reads `LedgerState` without mutation and returns
`accountID`, `currentCycle`, `nextCut`, `cycleAmount`, and `payable`
(`packages/analysis/lib/read_models/card_statement.dart`).

- The query normalizes the account ID and the named calendar day with `normalizedID` and
  `startOfDayUtc`. It returns `null` for a missing account, an inactive account, a non-card account,
  or a missing `statementDay` (`cardStatement`).
- `currentCycle` is `[cycleStart, nextCut)`. Monthly cuts use `shiftMonthThenClampDayUtc`, including
  short months and year rollover; the cut day starts the new cycle (`cardStatement`,
  `packages/domain/lib/src/time/calendar_day.dart`).
- `cycleAmount` sums negated negative, active, direct-card entries excluding transfers in
  `[cycleStart, min(nextCut, today + 1 day))`. Repayments and pocket activity contribute zero;
  analysis exclusion flags do not filter charges (`cardStatement`).
- `payable` is `max(0, -Accounting.accountTotal)` over active entries strictly before `nextCut`,
  with all existing source IDs and active pockets. There is no lower date bound or today cutoff:
  older unpaid debt, opening balances, and future entries before the cut participate. Repayments
  reduce the total debt; entries on or after the cut are excluded (`cardStatement`,
  `packages/domain/lib/src/accounting.dart`: `accountTotal`, `balance`, `applies`).

The Accounts surface reads `cardStatement` for each card row in
`app/lib/ui/common/accounts/account_sections.dart` (`_cardAmounts`), so it shares payable, cycle amount and
next cut with Overview; see [accounts-ui.md](accounts-ui.md). Contract examples live in
`packages/analysis/test/read_models/card_statement_test.dart`.

## Plan UI

The Money Plans UI lives in `app/lib/ui/plans/` and its tests in `app/test/ui/plans/` (see
`accounts-ui.md`, Plans segment). The Plans tile reads its chart and per-plan rows from `plansCashFlow` (see Plans outlook), so the
domain carries the occurrence data and the UI adds no money math.

- **Detail rows** (`plan_detail_view_model.dart`). Next is the next occurrence on or after today, or
  "Ended" when none remains. Account is the source name. Category is the category name, falling back to
  the uncategorized name; a transfer shows "To" with the destination account instead. Started is the
  anchor. Ends is "Never" or the end date.
- **Last added** (`app/lib/ui/common/plans/plan_projection.dart`, `lastAddedDate`). The app-side
  function returns the newest scheduled occurrence that the resolve cursor has covered, with the
  anchor included, by calling `plan.occurrences(after: anchor - 1 day, upTo: lastResolvedDate)` and
  taking its last value. Clamping by `endDate` happens inside `occurrences`. It returns null when
  nothing is covered, and the detail then shows "Not yet". It reads the schedule and cursor only,
  never History. Consequence (accepted limitation, pinned by
  `app/test/ui/common/plans/plan_projection_test.dart`): after Edit moves the First date earlier,
  Last added can show a date with no entry, and a later edit can show "Not yet" while History holds
  an entry.
- **Edit** opens an AppSheet form (`app/lib/ui/plans/plan_form/plan_form.dart`, header "Edit plan",
  footer "Save plan", no Cancel). Its rows use the shared `FormSheetRow`
  (`app/lib/ui/common/inputs/form_sheet_row.dart`). The template's sign is kept on save, and the source account is shown locked. Income and expense
  plans have a Category row (picker filtered to the plan kind); transfers hide it. Save runs
  `resolvePlans`. Editing the
  anchor or frequency does not retro-generate or delete existing entries.
- **Delete** asks through `showDestructiveConfirmation` and then runs `deletePlan`, which hard-deletes
  only the plan. Entries it already added stay in History. Plans have no recycle bin.

## Plan-generated entries

Entries carry no plan field, so `planGeneratedEntryIDs({ledger, window, today})` recognises plan-made
entries from their IDs. It returns the IDs of active entries dated inside the half-open `window`
that pass either check:

- The schedule check: the entry ID equals `OccurrenceID.make(plan.id, date)` for a date in the
  plan's current schedule walk, which starts at the anchor, runs up to `today`, and stops at the plan's
  `endDate`.
- The date check: the entry ID equals `OccurrenceID.make(plan.id, entry.date)` for some plan in the
  ledger, applied only to IDs whose version digit is 5, which filters out random IDs cheaply.

Limits: entries of plans that are no longer in the ledger (ended, deleted, or removed by cascade) are
not recognised. An entry with an unedited date is still recognised after its plan's `endDate` is
shortened before that date, because the date check has no `endDate` bound. An entry whose own date was
edited is not recognised once its plan's schedule no longer produces that date, either because the
schedule was edited or because the `endDate` was shortened before the original occurrence day. Fixed vs flexible spending
(`packages/analysis/lib/summaries/fixed_vs_flexible.dart`) is the consumer; its figures inherit these
limits (`packages/domain/test/plans/plan_generated_entries_test.dart`).

## Gotchas and invariants

- The seed plan cursor is guarded (`app/lib/boot/seed_data.dart`, `_plan`): `lastResolvedDate` is the
  anchor minus one day only when the anchor is after today, and the anchor itself otherwise. A fresh
  seed therefore projects its future anchors (the cursor is strictly-before them) and nothing is
  backfilled for past anchors, since `occurrences` is strictly-after on the cursor. Pinned by
  `app/test/boot/seed_data_test.dart` and `app/test/ledger/plans_outlook_seed_test.dart`.
- A resolve with nothing due returns `changes == []` and does not re-persist the plan.
- Blocked plans surface as Money > Plans notices and as the Overview plan notice. Nothing else reports
  them.
- Self-transfers on a flagged holder emit an expense and income of equal amount, netting to zero,
  with no explicit self-transfer branch - it falls out of the symmetry.
- The `[start, end)` window is the ruled convention for ALL window filters in the port.
- `packages/analysis/lib/read_models/plan_outlook.dart`: entries dated after today are scheduled, not booked. Validity does not depend on the date, so a rejected candidate means no later one passes.
- `packages/domain/lib/src/plans/plan_scheduling.dart`: occurrence math uses Euclidean division because `~/` rounds toward zero. `DateTime` overflows into the next month, so the day is clamped. The first-step search returns a step count at or before the first step dated on or after the date, so a forward scan never skips an occurrence.

## Requirements

- Occurrences compute from the anchor; month steps use `_addMonths` through
  `RecurrenceFrequency.stepFrom`. (`plan_scheduling.dart`)
- OccurrenceID is UUIDv5 over the **lowercase** normalized plan id and UTC day; all plan date math
  is UTC. (`occurrence_id.dart`)
- `resolvePlans(now)` dedupes by deterministic id, **stops the cursor at the first failure** and
  retries later dates, and retires an exhausted plan, at any time of its end date. (`plan_sweep.dart`,
  `recurring_plan.dart`: `isExhausted`, `ledger_state_plan_resolution.dart`)
- `updatePlan` throws `StaleResolutionCursor` when the anchor/frequency changes after resolution;
  `_validatePlan` hoists the category-kind check and rejects `endDate < anchor` as `ExhaustedPlan`.
  (`ledger_state_plans.dart`)
- Net worth splits by sign; pockets roll into the parent; archived and non-net-worth accounts are
  skipped. (`accounting.dart` §4.4)
- `Accounting.netWorth(before:)` excludes entries dated on or after the cutoff day.
  (`accounting.dart`; `accounting_net_worth_test.dart`)
- A net worth series point exists only from the first record month on, and `change.percent` is null
  unless the first value is above zero. (`net_worth_series_computation.dart`, `net_worth_series.dart`)
- Analysis uses half-open windows and a sealed `CategoryResolution`. (`accounting.dart` §5.4)
