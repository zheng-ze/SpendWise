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
| `monthWindow`, `startOfMonthUtc` and `DateRange.contains` in `packages/domain/lib/src/time/` | `monthWindow`, `startOfMonthUtc` and `contains` in `SpendWise/MonthWindow/Model.lean` | `SpendWise/MonthWindow/Theorems.lean` | `packages/domain/test/generated/month_window_cases.g.dart` |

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

`accountTotal` and `netWorth` are not proved.

The inputs of the cases are listed in `SpendWise/Balances/Cases.lean`.
`packages/domain/test/accounting_balance_proof_cases_test.dart` runs them against the Dart functions.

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

## Trusted and not proved

- The match between the Lean model and the Dart code. It is kept by review and by the generated
  cases, which test it on those inputs only.
- The `decimal` package.
- Dart's list sorting. The model sorts with its own insertion sort.
- Dart's `toLowerCase`. The cases use `String.toLower`, which changes ASCII letters only.
- Dart's `Set`. The model takes the holder IDs as a list.
- `DateTime`, including that `DateTime.utc` rolls month 13 into January and that `isBefore` orders
  UTC instants by their calendar fields.
- The Lean compiler and kernel.

## Rules

- The only allowed axioms are `propext`, `Classical.choice` and `Quot.sound`. The audit fails on any
  other, including the ones behind `sorry` and `native_decide`.
- Every declaration passes the kernel. The replay fails on one that skipped it, such as with
  `debug.skipKernelTC`, which records no axiom.
- No Mathlib or other Lean dependency without the owner's approval.
