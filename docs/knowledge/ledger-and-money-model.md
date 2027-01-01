# Ledger & Money Model

Last reconciled: 2027-01-01

## Feature overview

The pure-Dart domain layer: the value models, the in-memory `LedgerState`, and the mutators that
change it. This is the single source of truth the app mutates and persists. It depends on nothing
but the `decimal` package; a `flutter` import in `packages/domain/` is rejected by `pubspec.yaml`,
which makes framework-free a compiler-enforced boundary, not a convention.

Key terms: a **money source** is either an **account** or a **pocket**; both share one id space
and one table (`moneySources`). An **entry** is one recorded transaction (income, expense, or
transfer). A **category** labels spending or income with one level of nesting. A **plan** is a
recurring entry template. Every row moves through a **lifecycle**: `active`, `archived` (recycle
bin), `referenceOnly` (referenced but purged), or `tombstoned` (removed). A mutation returns a
`List<LedgerChange>`; rejections throw a sealed `LedgerError`.

## Error and change vocabulary

`LedgerError` (`ledger_error.dart`) has **15** cases, not the spec's "ten". Identified cases carry
an id and equality is by case + id: `IdCollision`, `UnknownAccount`, `UnknownHolder`,
`UnknownCategory`, `UnknownEntry`, `UnknownPlan`, `ExhaustedPlan`, `UnknownBudget`,
`InactiveReference`, `StaleResolutionCursor`, `SystemEntryLocked`. Plain cases (no id): `ZeroAmount`,
`CategoryTooDeep`, `CategoryKindMismatch`, `CategoryAlreadyBudgeted`. Each carries a persisted
`_case` lowerCamelCase string; changing it breaks stored rows.

`LedgerChange` (`ledger_change.dart`) has **11** cases: `UpsertAccount`, `UpsertPocket`,
`UpsertCategory`, `UpsertEntry`, `UpsertPlan`, `UpsertBudget`, `DeleteMoneySource`,
`DeleteCategory`, `DeleteEntry`, `DeletePlan`, `DeleteBudget`. `targetID` is total across all;
`LedgerChange.upsertSource(MoneySource)` dispatches to `UpsertAccount` vs `UpsertPocket`.

## Key files

- `packages/domain/lib/src/ledger_state/ledger_state.dart` — the container: five id-keyed maps
  (`moneySources`, `entries`, `binnedEntries`, `categories`, `plans`, `budgets`) and every mutator.
- `packages/domain/lib/src/ledger_state/invariants/ledger_state_invariants.dart` — the debug `assertInvariants`
  sweep run after every mutation.
- `packages/domain/lib/src/ledger_state/queries/ledger_state_queries.dart` — read-only queries and the
  reference-counting helpers used by purge.
- `packages/domain/lib/src/ledger_state/queries/ledger_state_attention.dart` and
  `packages/domain/lib/src/attention/attention_item.dart` - `LedgerState.attentionItems()` returns the
  sealed `AttentionItem` list for Needs attention, oldest entry first, empty when nothing needs action.
  The only kind is `EntryWithoutCategory` (fix: `AttentionFix.chooseCategory`): an active income or
  expense entry with no system kind that counts in analysis and resolves to `Uncategorized` (null or
  dangling category ID). Transfers, system entries, binned entries and entries excluded from analysis
  never appear, and dates ahead are included. Held imports, receipts and sync state are not built (#325).
- `packages/domain/lib/src/ledger_state/mutators/ledger_state_replay.dart` — validation-free replay used by
  load, the in-memory double, and seeding.
- `packages/domain/lib/src/ledger_state/mutators/ledger_state_replace.dart` - `replaceContents`, the
  whole-ledger replacement used by the Money Manager import (see `money-manager-import.md`).
- `packages/domain/lib/src/ledger_state/mutators/ledger_state_purge.dart` — the holder/category purge rule
  and the dereference sweep.
- `packages/domain/lib/src/ledger_state/mutators/ledger_state_entries.dart`, `ledger_state_holders.dart`,
  `ledger_state_categories.dart`, `ledger_state_plans.dart`, `ledger_state_budgets.dart` — the
  mutator groupings by row kind.
- `packages/domain/lib/src/entries/entry.dart`, `account.dart`, `sub_pocket.dart`,
  `money_source.dart`, `transaction_category.dart`, `holder_referencing.dart`,
  `category_resolution.dart` — the value models.
- `packages/domain/lib/src/ledger_change.dart`, `ledger_error.dart`, `lifecycle_state.dart`,
  `ids.dart` — the sealed change/error vocabularies and ID normalization.

## Module interactions

`Ledger` (app layer, `app/lib/ledger/ledger.dart`) is the only object allowed to touch
`LedgerState`; views and view models never hold a `LedgerState` reference. Every local
`Ledger` mutation runs the same pipeline: run the domain mutator, sweep invariants in debug,
publish the returned changes to the `EventBus`, then notify Riverpod listeners (`ledger_runtime.md`
§1.1). On a thrown `LedgerError` nothing happens — no change, no invariant sweep, no publish.

The persistence layer coalesces changes per row key (see `persistence.md` § Write pipeline) and rebuilds
state via `LedgerState.replaying(changes)`, which applies changes directly into the maps without
validation or cascade (`ledger_state_replay.dart`).

`Accounting` reads `LedgerState` as pure functions — balances, net
worth, and analysis classification — and never mutates it.

`cardStatement` is a separate pure read over `LedgerState`, exported with `CardStatement`
from `packages/domain/lib/domain.dart`. Statement-cycle and payable contracts live in
[recurring-plans-and-accounting.md](recurring-plans-and-accounting.md#card-statements)
(`packages/analysis/lib/read_models/card_statement.dart`).

## Lifecycle machine

The state machine, with the rule behind each edge (`ledger_state_purge.dart`,
`ledger_state_invariants.dart`):

- **Delete archives.** `deleteAccount` / `deletePocket` / `deleteCategory` set `archived`; nothing
  is removed and entries are always retained. Only plans and `deleteEntry` hard-delete. `archiveEntry`,
  `restoreEntry` and `purgeEntry` are available domain behavior; the swipe path still calls
  `deleteEntry` (hard delete) until the UI ticket replaces it.
- **Archive cascade.** Archiving an account also archives its active pockets and hard-deletes every
  plan touching the account or its pockets. Archiving a category archives its active children.
- **Restore reactivates.** `restoreAccount` / `restoreCategory` reactivate their archived children;
  `restorePocket` reacts only the pocket.
- **Restore blocks.** Restoring a pocket is a no-op unless its owning account is `active`; restoring
  a child category is a no-op unless its parent is `active`.
- **Purge forks.** An archived row referenced by entries becomes `referenceOnly` (kept, name still
  resolves); an unreferenced row is tombstoned (removed from the table).
- **referenceOnly is terminal-but-one.** No restore from `referenceOnly`; the only exit is
  tombstoning via the dereference sweep when the last referencing entry is deleted or retargeted.
- **Entries have a bin.** `entries` holds active entries only and drives Accounting, balances,
  analysis, budgets and plans. `binnedEntries` holds archived entries. `archiveEntry` moves an active,
  non-system entry to the bin and returns `[UpsertEntry(archived)]` with no sweep. `restoreEntry`
  moves a binned entry back and returns `[UpsertEntry(active)]`. `purgeEntry` removes a binned entry
  and returns `[DeleteEntry, ...sweep]`. An invalid target returns `[]` and never throws. An entry
  is never `referenceOnly` or `tombstoned`. `deleteEntry` stays a hard delete on either map for
  internal and seed use.
- **Binned entries count as references.** `entriesReferencing`, `entryCount`,
  `entryCountReferencing` and the purge and sweep helpers count active plus binned entries, so a
  purge never tombstones a row that a binned entry needs on restore.
- **Binned ids are taken.** `addEntry` throws `IdCollision` for an id in either map, `updateEntry`
  throws `UnknownEntry` for a binned id, and `resolvePlans` does not re-create a binned occurrence.

### The account-referencedness fix (Dart port)

An account counts as referenced while it has direct entry references **or** any pocket that is
itself referenced (not merely present). `purgeAccount` purges pockets first, then the account, so
each pocket's fate is settled before the account's referencedness is judged. A tombstoned pocket
detaches from its parent's `subPocketIDs` in the same step, and a parent left at zero references
with no surviving pockets is tombstoned too. See the regression tests in the purge and sweep code.

## Mutator contract

Every mutator validates, mutates, then returns the full `List<LedgerChange>` in order. Change
payloads are always the stored (post-normalization) values, so a subscriber can mirror state from
changes alone. Delete/restore/purge mutators do not throw: a missing id or wrong-lifecycle target
is a no-op returning `[]`.

- **Stored lifecycles.** `addAccount`, `addPocket` and `addCategory` accept `active` and `archived`
  rows and throw `InactiveReference(row.id)` for `referenceOnly` or `tombstoned`. `addEntry` and
  `updateEntry` accept only `active` entries.
- **Purging a referenced category** removes its plans and budget as it becomes `referenceOnly`.
- **Plans need an amount.** `addPlan` and `updatePlan` throw `ZeroAmount`. A saved zero-amount plan
  still loads and reports `ZeroAmount` when resolved.
- **Pocket transfer flag.** A pocket carries `incomingTransfersAsExpenses` only when its account type
  allows it: `addPocket`, `updatePocket` and `updateAccount` clear it otherwise. `analysisItems`
  and `Accounting.totals` also ignore the flag on a saved row whose account type does not allow it,
  both through `Accounting.expensingType`.
- **Entry validation** runs `validated(entry)` in order: zero amount, source holder, prior-reference
  exemption, category kind/lifecycle, destination holder, self-transfer accepted, destination
  lifecycle, then transfer normalization (a negative transfer is stored positive with endpoints
  swapped). The check order is observable.
- **`updateEntry` locks system entries.** An update can never change `systemKind`, in either
  direction. When the previous entry is a system kind, changing its
  `name`, `categoryID`, or `includeInAnalysis` throws `SystemEntryLocked(entry.id)`; amount, date,
  holders, and note stay editable (`setOpeningBalance` builds a `systemKind: openingBalance` entry with
  `includeInAnalysis: false`). A note-only edit on a system entry passes the existing validation path.
- **`replaceContents(replacement)`** validates first: `replacement.assertInvariants()` throws before
  anything changes. It then returns deletes for every current row (budgets, plans, active and binned
  entries, categories, money sources) followed by upserts for every replacement row (accounts,
  pockets, parent categories before children, entries, binned entries, plans, budgets), applies them,
  and resets `_lifecycleAtLastCheck` to null so an id shared with an old row does not trip the one-way
  lifecycle check. Replacing an empty ledger with an empty one returns `[]`.
  (`ledger_state_replace.dart`; `Ledger.runExclusive` hands the importer a callback that applies it as one batch and one revision bump)
- **`addPocket`** rejects a non-active parent (`inactiveReference`). **`addCategory`** and a
  reparenting `updateCategory` reject a category more alive than its parent the same way: an active
  subcategory cannot sit under a binned one, while an archived one can. Editing a saved row that
  already does is still allowed.
- **Plans have no prior-reference exemption** — every plan add/update requires fully active holders
  and category.
- **`subPocketIDs` ownership**: `addAccount` empties the set, `updateAccount` restores the existing
  set, so a caller can never create or rewrite pocket links through the account edit surface. Both
  normalize `statementDay` via `withNormalizedStatementDay()` (clamp to 1–28, non-card → `null`).
- **`updateAccount` pocket-demotion cascade.** Moving an account to a less-alive lifecycle demotes
  any pocket that would otherwise outlive it (`_alignPocketsWith`), appended after the account
  upsert, so a pocket is never more alive than its account.
- **`statementDay`** is normalized on both `addAccount` and `updateAccount`: cards retain `null`
  or a value clamped to 1-28; other account types store `null`
  (`ledger_state_holders.dart`, `accounts/account.dart`: `withNormalizedStatementDay`).

## Invariants

`assertInvariants` runs after every mutation in debug builds, and `LedgerState.replaying` runs it
unconditionally (`ledger_state_invariants.dart`), so a corrupt stored row fails the load. Replay
routes `UpsertEntry` by lifecycle: active to `entries`, archived to `binnedEntries`, any other
lifecycle to `entries` where clause 9 rejects it; `DeleteEntry` clears both maps. The clauses: keys
match ids (entries and binned entries); pocket links resolve and are exclusive; no orphan pocket; no dangling
entry reference (active and binned); category depth ≤ 2 with matching kinds and a non-ghost parent; entry-category
coherence (active and binned); no dangling plan reference; no stored exhausted plan; live entries are active and binned entries are archived (9); no stored
tombstone; `referenceOnly` implies referenced (recursively for categories); lifecycle monotonicity
(`archived → active` is the only back-edge); statement-day range; plans reference no leaving row;
a pocket may not outlive its account; no entry id sits in both `entries` and `binnedEntries` (18); at most one
budget per scope (19); a system entry has no destination (20); no stored transfer has a negative
amount, live or binned (21), so a saved row that does fails the load. The reference-count clause for accounts is checked by calling
the same helper the purge and sweep paths use, so the three can never drift.

## Gotchas and invariants

- **Transfer normalization**: a negative transfer is stored positive
  with source/destination swapped; "transfer of -100 A→B" and "transfer of 100 B→A" are one fact.
  Self-transfers (`destinationID == sourceID`) are legal and net to zero in balance and analysis.
- **Prior-reference exemption** applies per reference: editing an entry whose source is now archived
  is fine, but retargeting that entry's destination to an archived holder throws. Same-category on
  edit is exempt; switching to an inactive category throws.
- **Wrong-flavor ids**: `deleteAccount(pocketID)` is a no-op, but `updateAccount` on a pocket id
  throws `unknownAccount`; `updatePocket` on an account id throws `unknownHolder`.
- **Entry note**: `Entry` carries an optional `note` (`packages/domain/lib/src/entries/entry.dart`).
  The constructor trims the input and stores null for null, empty and whitespace-only values, so
  every constructed entry has `note == null` or a nonempty string equal to its own trim. The note
  participates in `==` and `hashCode`, so entries differing only by note compare unequal and
  note-only changes are visible through `UpsertEntry` equality. `settingLifecycle` and the
  negative-transfer reconstruction in `_validated`
  (`packages/domain/lib/src/ledger_state/mutators/ledger_state_entry_validation.dart`) forward the
  note unchanged. Fresh opening balances, balance adjustments and seed entries
  carry no note. The entry note never affects balances, categories,
  references, lifecycle eligibility or accounting; a template note flows into
  each generated occurrence through `makeEntry` without changing occurrence
  timing, ids or validation. (tests
  `packages/domain/test/entries/entry_note_test.dart`)
- **Template note**: `EntryTemplate` carries an optional `note`
  (`packages/domain/lib/src/entries/entry_template.dart`), normalized exactly
  like `Entry.note`: trim, null for null/empty/whitespace-only input, internal
  whitespace and case preserved. It participates in `==` and `hashCode`, so
  templates differing only by note compare unequal. `makeEntry` forwards the
  note into every new occurrence. Old callers omitting note stay note-free, and
  plan resolution skips existing active/binned occurrence ids, so a template
  note change affects only subsequently generated occurrences. (tests
  `packages/domain/test/entries/entry_template_note_test.dart`)
- **`double` anywhere in `packages/domain/lib/` is a defect**; money is `Decimal`. IDs are lowercase
  uuid strings normalized at every construction boundary. Int-coded enums (`LifecycleState`,
  `AccountType`, `CategoryKind`) carry an explicit `code`; never persist `enum.index`.
- `packages/domain/lib/src/ledger_state/mutators/ledger_state_replace.dart`: a replacement row can reuse an old row's id with a lifecycle that moves back (such as `referenceOnly` to `active`), which the one-way lifecycle check would reject.
- `packages/domain/lib/src/ledger_error.dart` codes are persisted, so renaming one breaks stored rows. `lifecycle_state.dart` is change-stream only and never stored.
- `packages/domain/lib/src/accounting/decimal_math.dart` rounds exact quotients half away from zero, toward negative infinity or toward positive infinity, by function name.

## Property tests

`packages/domain/test/ledger_state/properties/` and `packages/analysis/test/properties/` run random
operation sequences from `packages/test_support/lib/ledger_properties.dart`. CI uses seed 703;
`PROPERTY_SEED` (1 or higher) and `PROPERTY_RUNS` override it. A failure prints the shrunk sequence.
Each step reads as `LedgerOp(kind, picks)`, which `applyLedgerOp(propertyFixture(), op)` replays.
A new public mutator needs a `LedgerOpKind`; the mutation property fails if a kind is never
accepted or never declined. Daily and one-off plan resolution agree on everything except
`lastResolvedDate`, which records the last due date in one and the resolve date in the other.

## Proofs

`Accounting.applies` and `Accounting.balance` have a Lean model in `proofs/SpendWise/Balances/`,
with theorems that a transfer leaves the sum of all balances unchanged. See `proofs/README.md` for
the theorems and what they assume. `balance` normalizes the queried ID but `applies` compares holder
IDs as given, so callers pass normalized IDs, as `moneySources` keys are.

`accountTotal`, `netWorth`, `totals` and `expensingType` have a model in `proofs/SpendWise/NetWorth/`.
Its theorems cover the asset and liability split, the effect of a transfer, the cutoff and the exact
income and expense of each entry.

## Requirements

- Money is `Decimal`, never `double`; IDs are normalized lowercase uuids; int-coded enums carry an
  explicit `code`. (CONTEXT.md domain rules)
- `LedgerState.replaceContents` swaps the entire contents atomically and returns the ordered changes;
  an invalid replacement leaves the receiver unchanged. (`ledger_state_replace.dart`)
- Every `LedgerState` mutation validates, mutates, and returns `List<LedgerChange>` in order.
  (`ledger_state.dart`)
- `assertInvariants` runs after every successful mutation in debug builds. (`ledger_state_invariants.dart`)
- Delete archives and retains entries; purge moves referenced rows to `referenceOnly` and
  unreferenced rows to tombstoned; only the dereference sweep moves a row to `tombstoned`.
  (`ledger_state_purge.dart`, `ledger_state_invariants.dart` clause 12)
- An account is referenced while it has direct entry references or any self-referenced pocket;
  `purgeAccount` purges pockets before the account. (`ledger_state_purge.dart`, `ledger_state_queries.dart`)
