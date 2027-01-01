# Domain invariants

Relevant when touching `packages/domain/lib/src/ledger_state*.dart` or anything that mutates
`LedgerState`. Not needed for UI-only or persistence-only work.

**Illegal states are unreachable; invariants only catch what slips.** `_checked` runs
`assertInvariants` inside `assert(() {...}())`, so the check after a mutation is debug-only, while
`replaying` and `replaceContents` run every clause in all builds. The state maps are
private behind `UnmodifiableMapView`, and `_detachAndTombstonePocket` is the sole remover of a
pocket row — those two are what make the bad states impossible rather than merely unlikely. Reject
rather than silently coerce: `addPocket` throws on a non-active parent, and a category's `kind` is
fixed at creation. A check that must hold in release needs a real throw, not an `assert`.

**Keep file scope small and single-purpose.** `LedgerState` is split by concern into `part` files.
Split by concern, not by symbol count.

## Transfers

- A stored transfer never has a negative amount. `addEntry` and `updateEntry` swap its ends and
  invariant clause 21 rejects a stored one, so a saved row that has one fails the load.

## System entries

- A system entry (`systemKind` set) has no destination. `addEntry` and `updateEntry` throw
  `SystemEntryLocked`, and invariant clause 20 catches a stored one.

## Budgets

Distilled from past sessions. Reconcile against `docs/knowledge/budgets.md`: a budget design was
reverted once and re-committed, and some sessions predate later refactors.

- A budget scopes to a single category, or to every category when unscoped. It never spans multiple
  categories.
- Budgets support create, update and delete. An update replaces the budget's single limit and keeps its category.
- Budget start uses a half-open `[start, end)` window. Guard adding an entry earlier than the current
  earliest entry after the budget exists.
