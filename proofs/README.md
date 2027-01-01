# Proofs

Lean 4 proofs about pure SpendWise functions. Each proved Dart function has a hand-written Lean
model, theorems about that model, and Dart test cases computed by the model.

## Setup

Install [elan](https://github.com/leanprover/elan), the Lean version manager. It puts `lake` in
`$HOME/.elan/bin`. If your shell does not have that folder on `PATH`, add it:

```sh
export PATH="$HOME/.elan/bin:$PATH"
```

elan reads `proofs/lean-toolchain` and downloads that Lean version on first use.

## Checking

```sh
tool/check_proofs.sh
tool/check_proofs.sh --update
```

The first command builds the proofs, audits their axioms, replays every declaration through the
kernel with `leanchecker` and fails when the committed cases differ from the model. `--update` does
the same and rewrites the cases. The audit must also reject the three known violations in
`Canary.lean`, and the replay must reject the unchecked theorem in `CanaryUnchecked.lean`, which
shows that both work on each run. CI runs the first command in the `Lean proofs` job of the Quality
workflow, on a pull request that changes the proofs, a generated case file, the script or
`.github/workflows/proofs.yml`.

## Bumping the Lean version

Change these two together:

- the version in `proofs/lean-toolchain`;
- `LEAN_SHA256` in `.github/workflows/proofs.yml`, the SHA-256 of the
  `lean-<version>-linux.tar.zst` asset of that release.

## What is proved

| Dart function | Lean definition | Theorems | Case file |
| --- | --- | --- | --- |
| `largestRemainderSharePercents` in `packages/analysis/lib/percent_shares.dart` | `SpendWise.Shares.sharePercents` in `SpendWise/Shares/Model.lean` | `SpendWise/Shares/Theorems.lean` | `packages/analysis/test/generated/share_cases.g.dart` |
| `Accounting.applies` and `Accounting.balance` in `packages/domain/lib/src/accounting.dart` | `SpendWise.Balances.applies` and `SpendWise.Balances.balance` in `SpendWise/Balances/Model.lean` | `SpendWise/Balances/Theorems.lean` | `packages/domain/test/generated/balance_cases.g.dart` |
| `Accounting.accountTotal`, `netWorth`, `totals` and `expensingType` in `packages/domain/lib/src/accounting.dart` | the same names in `SpendWise/NetWorth/Model.lean` | `SpendWise/NetWorth/Theorems.lean` | `packages/domain/test/generated/net_worth_cases.g.dart` |
| `monthWindow`, `startOfMonthUtc` and `DateRange.contains` in `packages/domain/lib/src/time/` | `monthWindow`, `startOfMonthUtc` and `contains` in `SpendWise/MonthWindow/Model.lean` | `SpendWise/MonthWindow/Theorems.lean` | `packages/domain/test/generated/month_window_cases.g.dart` |
| `RecurrenceFrequency.stepFrom` and `stepCountBefore` in `packages/domain/lib/src/plans/plan_scheduling.dart`, `RecurringPlan.nextOccurrence` and `occurrences` in `recurring_plan.dart` | the same names in `SpendWise/Recurrence/Steps.lean` and `Model.lean` | `SpendWise/Recurrence/Theorems.lean` | `packages/domain/test/generated/recurrence_cases.g.dart` |
| `budgetSpend`, `monthExpenseSpend`, `derivedAllSpendingCap`, `budgetCountedEntries`, `budgetCountedTotal` and `classify` in `packages/analysis/lib/`, `resolveEntryCategory` in `packages/domain/lib/src/entries/` | the same names (`resolveCategory` for `resolveEntryCategory`) in `SpendWise/Budgets/Model.lean` | `SpendWise/Budgets/Theorems.lean` | `packages/analysis/test/generated/budget_cases.g.dart` |
| `sweepPlan` in `packages/domain/lib/src/plans/plan_sweep.dart`, `RecurringPlan.isExhausted` in `recurring_plan.dart`, and `_resolvePlans`, `_recordOccurrence` and `_applyOutcome` in `ledger_state_plan_resolution.dart` | `SpendWise.PlanSweep.sweep`, `isExhausted` and `step` in `SpendWise/PlanSweep/Model.lean` | `SpendWise/PlanSweep/Theorems.lean` | `packages/domain/test/generated/plan_sweep_cases.g.dart` |

### Shares

The model takes amounts as integers at one shared decimal scale and returns shares in tenths of a
percent. The theorems hold for any tie order. The first three assume that no amount is negative and
that the sum is above zero.

- `sharePercents_ok`: the function returns one share per amount.
- `shares_sum`: the shares add up to exactly 100.0 percent.
- `share_close`: every share is less than one tenth of a percent away from the exact share.
- `sharePercents_scale`: writing every amount with more decimal places changes nothing, including a
  rejection.
- `sharePercents_rejects`: a non-empty list is rejected exactly when an amount is negative or the sum
  is zero.

The inputs of the cases are listed in `SpendWise/Shares/Cases.lean`.
`packages/analysis/test/percent_shares_proof_cases_test.dart` runs them against the Dart function.

### Balances

The model takes amounts as integers at one shared decimal scale, holder IDs as a list and the
normalization of the queried ID as a function. A transfer is an entry with a destination. The sum
theorems assume holder IDs without duplicates that are already normalized. The model takes entry IDs
as already lowercase, as the Dart `Entry` constructor makes them.

- `balances_sum`: the balances of all holders add up to the amounts of the applied entries that are
  not transfers.
- `transfer_conserves_total`: a transfer added anywhere leaves that sum unchanged. It holds for every
  transfer, including one between unknown holders, and for any sign of the amount.
- `unknown_transfer_changes_nothing`: a transfer naming an unknown source or destination changes no
  balance.
- `balance_scale`: multiplying every amount by a factor multiplies every balance by it.

The inputs of the cases are listed in `SpendWise/Balances/Cases.lean`.
`packages/domain/test/accounting_balance_proof_cases_test.dart` runs them against the Dart functions.

### Net worth and totals

The model builds on the balance model, with amounts as integers at one shared decimal scale. It holds
the money sources as a list, each under its own ID, and takes the source IDs of `totals` as a
parameter, as the Dart function does. It takes every stored ID as already normalized, as the Dart
constructors make them. The cutoff covers UTC instants only. A holding is an active account that is
included in net worth, or an active pocket of one.

- `netWorth_split`: assets are the sum of the positive account totals and liabilities the negated sum
  of the negative ones, so the two are never netted. `netWorth_nonneg` and `netWorth_difference`
  follow from it.
- `transfer_changes_net`: a transfer between known holders, dated before the cutoff day, changes
  assets minus liabilities by its amount times (destination is a holding - source is a holding). It
  assumes normalized source IDs and unique holdings, which `holdings_nodup` derives from unique
  source IDs and pocket links that name one pocket once and never name an account.
- `netWorth_before` and `entry_outside_cutoff`: only entries dated before the cutoff day count.
- `totals_skipped`, `totals_income`, `totals_expense` and `totals_transfer`: the exact result for
  each entry.
- `expensing_account`, `expensing_pocket` and `expensing_unknown`: which holders expense incoming
  transfers.
- `totals_nonneg`: income and expense are not negative when a transfer's amount is not negative,
  which `assertInvariants` requires of a stored transfer.

The inputs of the cases are listed in `SpendWise/NetWorth/Cases.lean`.
`packages/domain/test/accounting_net_worth_proof_cases_test.dart` runs them against the Dart
functions.

### Month windows

The model holds a UTC `DateTime` as year, month, day and microsecond of the day, ordered field by
field. It models no month lengths or leap years, because these functions compute neither. The
theorems cover UTC instants only: `monthWindow` reads calendar fields and `contains` compares
instants, so a local `DateTime` near a month boundary can fall outside its own window.

- `window_nonempty`: every window starts before it ends.
- `window_ends_at_next_start`: each window ends where the window of the following month starts.
- `date_in_own_window`: a date with a month from 1 to 12 and a day of 1 or later is in the window of
  its month.
- `only_own_window`: a window holds such a date exactly when it is the window of the date's month.

The inputs of the cases are listed in `SpendWise/MonthWindow/Cases.lean`.
`packages/domain/test/time/month_window_proof_cases_test.dart` runs them against the Dart functions.
Leap years and month lengths are checked only by these cases.

### Recurrence

The theorems hold for all five frequencies, including month-end clamping and leap years. They assume
that the anchor and the reference are real calendar days. The end date is optional and unrestricted.

- `number_lt_iff`: the day number that the theorems compare orders days as the month window
  model's `Before` orders them, by year, month and day.
- `addDays_moves`: adding days moves a date that many days along, in both directions.
- `before_estimate`: every step before `stepCountBefore` falls before the reference day.
- `stepFrom_increasing`: a later step falls on a later day.
- `nextOccurrence_some` and `nextOccurrence_none`: the function returns the earliest occurrence on or
  after the reference day, or nothing when that occurrence is past the end date.
- `occurrences_mem`: the list holds exactly the occurrences after `after`, up to `upTo` and the end
  date.
- `occurrences_ascending`: the list ascends strictly, so it holds each occurrence once.

The model holds the anchor and end date as calendar days, as `RecurringPlan` stores them. Arguments
of `nextOccurrence` and `occurrences` carry a time of day, which both drop. `stepFrom` and
`stepCountBefore` are modelled for calendar days only.

The cases are built in `SpendWise/Recurrence/Cases.lean`.
`packages/domain/test/plans/recurrence_proof_cases_test.dart` runs them against the Dart functions.

### Budgets

`SpendWise/Budgets/Spec.lean` states what an entry costs a budget without the classification that the
model mirrors. The theorems about spend and the listed entries compare the model with it;
`cap_adds_unparented` and `unscoped_eq_month` relate model functions to each other. The theorems that
take a month assume one from 1 to 12 and entry dates that are real calendar days.

- `spend_eq_cost`: spend is the sum of what the entries cost the budget.
- `counted_rows`: the listed entries are exactly the charged ones, in order, each with its cost.
- `counted_total_eq_spend`: the total under the list is the spend.
- `category_spend_splits`: with two category levels, a budget on an existing top category counts the
  entries filed under it plus what each of its subcategories' budgets would count.
- `cap_adds_unparented`: the derived cap adds the limits of the budgets with no budget on their
  parent.
- `capped_spend_counts_once`: with two category levels and one budget per category, the budgets in
  the cap count each expense in a budgeted category exactly once.
- `capped_spend_le_month`: with one budget per category and non-negative transfer amounts, those
  budgets never count more than the month's spend.
- `unscoped_eq_month`: an all-spending budget's spend is the month's spend.
- `spend_scale`: multiplying every amount by a positive factor multiplies spend by it.

The theorems about the cap assume budgets that each name a category. Given an all-spending budget,
`derivedAllSpendingCap` would leave out every top category; both callers, in `packages/analysis/lib/budgets/`, pass category
budgets.

The model takes amounts as integers at one shared decimal scale and takes "transfers into this holder
count as expenses" as a supplied function, which the cases take from the net worth model's
`expensingType`. `assertInvariants` requires two category levels, one budget per scope and
non-negative transfer amounts of a stored ledger.

The inputs of the cases are listed in `SpendWise/Budgets/Cases.lean`.
`packages/analysis/test/budget_proof_cases_test.dart` runs them against the Dart functions.

### Plan resolution

The model covers one plan and identifies an entry by its occurrence day. `record` is any accept or
reject answer for each occurrence and call, so entry validation is not modelled. The theorems assume
a stored plan, a valid cursor and valid call days.

- `mem_added`, `mem_failed` and `retires_iff`: one sweep adds exactly the due, unrecorded, accepted
  occurrences, reports exactly the rejected ones, and retires the plan exactly when the end date has
  arrived and nothing failed.
- `added_not_recorded` and `added_nodup`: a sweep never adds a recorded occurrence or adds one twice.
- `sweep_repeat`: the same call a second time leaves the recorded days, cursor and plan as they were.
- `nothing_lost`: after any calls, one accepting call records every occurrence then due after the
  starting cursor.
- `retired_complete`: a retired plan has every occurrence after the starting cursor and up to its
  end date recorded.
- `same_sweeps`, `same_run` and `timing_independent`: with fixed answers, calling at several times
  and calling once at the latest time record the same days, and no later call can tell them apart.
  The two cursors can differ.

The cases are built in `SpendWise/PlanSweep/Cases.lean`.
`packages/domain/test/plans/plan_sweep_proof_cases_test.dart` runs them against the Dart function.

## Trusted and not proved

- The match between the Lean model and the Dart code. It is kept by review and by the generated
  cases, which test it on those inputs only.
- The `decimal` package.
- Dart's list sorting. The model sorts with its own insertion sort.
- Dart's `toLowerCase`. The cases use `String.toLower`, which changes ASCII letters only.
- Dart's `Set` and `Map`. The models take holder IDs, money sources and entries as lists.
- That no category ID equals the synthetic bucket ID of a transfer counted as an expense.
- `DateTime`, including that `DateTime.utc` rolls month 13 into January and that `isBefore` orders
  UTC instants by their calendar fields.
- `startOfDayUtc`. The net worth model assumes that it clears the time of a UTC instant.
- `Duration.inDays` and reading the calendar fields of a local `DateTime`. The recurrence model's
  calendar has no first or last year.
- For plan resolution: occurrence IDs never collide, and between calls no recorded entry is purged
  and the plan is not edited.
- How `LedgerState` applies a sweep. The plan resolution cases run `sweepPlan` and apply its outcome
  in the test.
- Time-zone offsets. The recurrence and plan resolution models read calendar fields only, so the
  plan resolution cases pass with or without `isExhausted` dropping the time of `asOf`. The
  local-time tests east of UTC check that.
- The Lean compiler and kernel.

## Rules

- The only allowed axioms are `propext`, `Classical.choice` and `Quot.sound`. The audit fails on any
  other, including the ones behind `sorry` and `native_decide`.
- Every declaration passes the kernel. The replay fails on one that skipped it, such as with
  `debug.skipKernelTC`, which records no axiom.
- No Mathlib or other Lean dependency without the owner's approval.
