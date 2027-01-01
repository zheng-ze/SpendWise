# Persistence

Last reconciled: 2027-01-01

## Feature overview

The durable layer: a `LedgerStore` contract backed by Drift (SQLite), an in-memory implementation
for tests, the ordered write pipeline with debounce and per-row coalescing, and the
domain-to-row mapping. Ledger rows mirror the domain models 1:1 and must never leak past the store.
Lives in `app/lib/persistence/`.

## Key files

- `app/lib/persistence/store/ledger_store.dart` - the `LedgerStore` abstract contract.
- `app/lib/boot/save_banner_state.dart` - `SaveBannerState` (`clear`, `retrying`, `failedWillRetry`) and
  `SaveErrorHandler`; it lives in `boot/` so `app/lib/ui/` reads it without importing `persistence/`.
- `app/lib/persistence/store/drift_ledger_store.dart` - the Drift implementation: configuration
  constants, state fields, `start`, `enqueue`, `seedIfFirstLaunch`, `flushNow`. Split into parts:
  `drift_store_loading.dart` (`loadChanges`), `drift_store_scheduling.dart` (debounce, save
  cycle, retry), `drift_store_writes.dart` (row keys, coalescing, applying changes) and
  `store_failures.dart` (`PersistenceBarrierFailure`, `StoreDisposedFailure`).
- `app/lib/boot/save_state.dart` - `SaveStateNotifier`, the consumer that holds the latest
  `SaveBannerState` for the app. Overview's save notice maps `retrying` and `failedWillRetry` to its copy
  (`ledger-runtime.md`, `overview-ui.md`).
- `app/lib/persistence/database/ledger_database.dart`, `ledger_database.g.dart`, `tables.dart` -
  schema and generated row models.
- `app/lib/persistence/mappers/mappers.dart` - domain to row mapping.
- `app/lib/persistence/database/database_connection.dart` - `openLedgerConnection`, which imports
  `database_connection_native.dart` directly (no conditional import; web support was dropped in
  commit `e7a963d`).
- `app/lib/persistence/database/database_connection_native.dart` - `openConnection`, which opens a
  `NativeDatabase` file under the app's documents directory on every supported platform (Android,
  iOS, macOS, Windows, Linux).
- `app/lib/persistence/store/persistence_processor.dart` - bus-to-store bridge (also
  `ledger_runtime.md`).

## Module interactions

`PersistenceProcessor` subscribes to the `EventBus` and forwards each `List<LedgerChange>` batch to
`store.enqueue` with the same batch boundaries and no filtering. `Ledger` publishes through the bus;
UI never touches it. `load()` rebuilds `LedgerState` via `LedgerState.replaying(changes)`, which
bypasses validation by design: it never calls the domain mutators, so no `LedgerError` and no cascade
runs (`persistence.md` §5). It then runs `assertInvariants` in every build, so a corrupt stored row
fails the load. Replay is shared by `load()`, the in-memory double, and seeding.

## `LedgerStore` contract

| Member | Contract |
|---|---|
| `load()` | Reads every row of every ledger table, maps to domain, rebuilds `LedgerState` by replay. Archived entry rows (lifecycle 1) replay into `binnedEntries`. Throws on failure, including an invariant violation in the stored rows. Boot-time only. |
| `seedIfFirstLaunch(changes)` | Does nothing when `store_meta.has_seeded` is set; otherwise enqueues the seed changes and awaits `flushNow()` with the flag riding the first save. |
| `start()` | Lets saves be scheduled and arms the debounce if writes are already pending. Idempotent; `flushNow` also starts the store, but saves at once instead of arming the debounce. |
| `enqueue(changes)` | Synchronous, non-blocking; empty list is a no-op; batches are buffered in call order. |
| `flushNow()` | Barrier: everything enqueued before the call is on disk when it returns. Writes enqueued later are not waited for. Throws `PersistenceBarrierFailure` if a save cycle gives up with a covered write still unsaved. See "Ordering rules". |
| `setErrorHandler(h)` | Registers the single save-state callback; replaces it; no multicast. |
| `dispose()` | Synchronous and idempotent. Cancels the store's timers, drops the error handler and starts no further save attempt. An open transaction may still commit or fail. A `flushNow` or seed that is waiting then completes. Later `enqueue`, `start`, `load`, `seedIfFirstLaunch` and `setErrorHandler` throw `StoreDisposedFailure`; a later `flushNow` returns when nothing is unsaved and otherwise throws `PersistenceBarrierFailure`. |
| `SaveBannerState` | `clear`, `retrying`, and `failedWillRetry`; the handler signature is `void Function(SaveBannerState)`. (`save_banner_state.dart:SaveBannerState`, `SaveErrorHandler`) |

Ledger-row conventions (tables mixing in `LedgerRow` in `tables.dart`): `LedgerRow` holds only
`lifecycle`, an `INTEGER` raw value. IDs are lowercase `TEXT` PKs; money is `Decimal` `TEXT` (never
`REAL`); dates are epoch-millis UTC `INTEGER`; booleans are `INTEGER` 0/1. `store_meta` mixes in
nothing: it holds `id` (constrained to 0) and `has_seeded`. The `entries` table carries nullable
`note` (`TEXT`) and `system_kind` (`INTEGER`) columns alongside the other entry fields. `plans`
flattens the `EntryTemplate` into `template_*` scalar columns, including nullable `template_note`
(`TEXT`). `budgets` holds `id`, nullable `category_id` and `limit_amount` (`TEXT`, the budget's one
limit).

## Write pipeline

Constants: `debounce = 250 ms`, `maxRetries = 2`, `retryBackoff = 200 ms` (`drift_ledger_store.dart`).

1. **Ordered buffer** - `enqueue` appends each batch to `pending` synchronously; two enqueues stay
   in sequence, which makes last-write-wins coalescing correct.
2. **Debounce** - once started, each enqueued batch cancels the previous timer and starts a fresh
   250 ms one; a burst produces one save about 250 ms after the last edit.
3. **Coalescing** - at flush, keep only the last change per row key `(_RowKind, id)`, preserving
   survivor order. The row kinds are money sources (accounts and pockets share one kind), categories,
   entries, plans and budgets, and the id is lowercase-normalized. Upserts and deletes coalesce in
   the same keyspace, so `UpsertPocket` followed by `DeleteMoneySource` for one id applies only the
   deletion, while identical ids in different kinds stay independent. Coalescing spans everything in
   `pending`, not a single enqueue batch. (`drift_store_writes.dart:_rowKey`, `_coalesce`)
4. **Flush, retry, rollback** - one SQLite transaction applies the coalesced writes, plus the seed
   flag when seeding. A failed attempt retries up to `maxRetries` times, reporting `retrying` (except
   during a timed retry) and waiting `retryBackoff` between attempts. After the last attempt the
   cycle reports `failedWillRetry`, arms a timed retry and returns. Only a committed transaction
   removes its prefix from `pending`, so retries and later cycles recompute coalescing from the
   still-pending changes. A successful cycle reports `clear`, but only after a non-clear report.
   (`app/lib/persistence/store/drift_store_scheduling.dart:_runCycle`)
5. **`flushNow` barrier** - starts the store if needed, records how many changes must be committed
   to cover everything pending, and cancels the debounce timer, all before its first `await`; an
   `await` between those steps could cancel the timer of a later write. It then awaits any in-flight
   save and runs save cycles until that many changes are committed. A cycle still takes everything
   pending, so a later write can share a transaction with a covered one. A cycle that gives up makes
   `flushNow` throw `PersistenceBarrierFailure` carrying that cycle's failure. Later writes keep their
   own debounce or timed retry. (`drift_ledger_store.dart:flushNow`,
   `drift_store_scheduling.dart:_runCycle`)

## Replace-all batches and rollback

The Money Manager import publishes one replacement batch holding a delete for every
current row and an upsert for every replacement row (`ledger_state_replace.dart`). The store needs
no special case. `enqueue` adds the whole batch to `pending` in one synchronous call, and the old and
new ids differ, so coalescing keeps every delete and every upsert and the batch commits in one
SQLite transaction. The import touches neither `store_meta` (so `has_seeded` stays set and a wiped
ledger is not re-seeded) nor SharedPreferences.

If the barrier fails, `MoneyManagerImporter` replaces the ledger again with the pre-import
snapshot. The failed transaction rolled back, so the disk still holds the original rows, and
`pending` now holds the import batch followed by the rollback batch. Coalescing keeps only the last
change per row: for each original id the re-upsert of the original row, and for each new id the
delete of a row that never reached disk. The debounce cycle armed by the rollback enqueue (250 ms,
which cancels the timed retry) commits that set, and the disk ends equal to the original. Tests:
`app/test/persistence/drift_ledger_store_test.dart`, group `replace batch`. See
`money-manager-import.md`.

## Ordering rules

The store, the importer and boot Retry are tested against these rules in every order of events up to a
fixed length, and in longer random orders from fixed seeds:

1. When `flushNow` returns normally, everything enqueued before it is on disk.
2. After a crash, disk equals the ledger at some batch boundary.
3. An import ends fully old or fully new, and a relaunch agrees with the outcome the user was told.
4. `flushNow` fails only if a batch enqueued before it is not on disk, and does not keep waiting
   once those batches are.
5. If the app stays alive and the disk recovers, disk catches up with the ledger.
6. A store whose boot failed or was replaced arms no more retries and reports nothing more.
7. The first-launch seed is saved at most once. Retry closes the old database before the new store
   reads `has_seeded`, so the old store can no longer commit its seed.
8. Saved data never goes back to an earlier batch, except for an import rollback.

The ledger is locked while an import runs, so no edit can be lost to a rollback (see
`money-manager-import.md`, "Ledger lock").

`NativeDatabase` runs on the main isolate, so a save commits before any timer or tap can run. The
ordering tests also place edits in the middle of a save, which a background isolate would allow. A
test in `database_connection_native_test.dart` uses the app's connection and fails if a save starts
yielding to the event loop.

How the tests work:

- `app/test/support/persistence_ordering/` holds the harness. `VirtualClock` fires only the earliest due
  timer. `GatedSaves` holds each save until the test lets it succeed or fail. `OrderingWorld` runs the
  real store, ledger and importer and checks rules 1 to 5 and 8 after every step. `ordering_rules.dart`
  holds the rules.
- `app/test/persistence/persistence_ordering_test.dart` runs the sequences.
- `app/test/boot/app_boot_retry_ordering_test.dart` covers rules 6 and 7.
- `app/test/persistence/store_crash_test.dart` copies a database file in the middle of a commit and
  reopens it. It covers an app crash, not power loss.
- A known defect has a test that pins today's wrong behavior and names its ticket. The fix makes that
  test fail and must change it to the correct behavior.

## Deleting rows and load

A delete change issues a typed drift `DELETE` by id and the row is gone. `DeleteMoneySource` deletes
the id from `accounts` and from `sub_pockets` in one atomic `batch`; money-source ids are unique
UUIDs, so at most one table holds a row. `load()` reads every row of every table with a typed select,
maps each via the row mappers, and rebuilds in the order accounts, pockets, categories, entries,
plans, budgets (`drift_store_loading.dart:loadChanges`). It is the one read without a `limit`
(DATA-3 seam) because `LedgerState` holds the whole ledger in memory. Raw SQL (`customSelect`,
`customStatement` and the other `custom*` calls) lives only in `app/lib/persistence/database/`
(DATA-1), and a function that writes twice wraps the writes in `transaction` or a `batch` (DATA-4).

## Archived entries

Archiving an entry publishes `UpsertEntry` with lifecycle 1. The store writes it like any other
upsert. Restoring writes lifecycle 0 the same way, and purging deletes the row as described above.
`entries.lifecycle` already exists and the mappers round-trip it. `load()` selects every row, so
archived rows come back, and `LedgerState.replaying` routes them into `binnedEntries` and rejects any
other non-active lifecycle on a live entry. A corrupt stored row fails the invariant sweep, and boot
shows "Couldn't load your data" with Retry.

Downgrading the app while binned entries exist is unsupported: an older build replays lifecycle 1
rows into `entries`, fails the invariant sweep at boot, and cannot start until the app is upgraded
again. (`app/lib/persistence/store/drift_store_loading.dart:loadChanges`,
`app/lib/persistence/mappers/mappers.dart:entryToRow`; tests
`anArchivedEntryPersistsAsLifecycleOneAndReloadsIntoTheBin`,
`restoringAnArchivedEntryPersistsLifecycleZero`, `purgingAnArchivedEntryRemovesTheRow` in
`drift_ledger_store_test.dart`)

## Entry note and complete entries-row writes

`Entry.note` (`packages/domain/lib/src/entries/entry.dart`) is an optional trimmed string: the
constructor trims the input and maps null and the empty result to null, so a stored note is always
its own trim. `entryFromRow` maps `row.note` into `Entry` and `entryToRow` maps `entry.note` back
(`app/lib/persistence/mappers/mappers_entries.dart`). A row with SQL `NULL` loads as no note with
every other field unchanged, and a whitespace-only note stores as SQL `NULL`.

Every `UpsertEntry` writes the complete mapped entries row through
`entryToRow(entry).toCompanion(false)` (`app/lib/persistence/store/drift_store_writes.dart`). Present
nullable companion values make a null `category_id`, `destination_id`, `note` or `system_kind` clear
its SQL column on conflict updates. Other tables keep their current insertable and null-omission
behavior. (tests `entry note persistence` in `drift_ledger_store_test.dart`, noted and absent-note
mapping tests in `mappers_test.dart`)

## Plan template note

`EntryTemplate.note` is an optional trimmed string normalized at construction like `Entry.note`.
`planFromRow` maps `row.templateNote` into the template and `planToRow` maps `plan.template.note`
back (`app/lib/persistence/mappers/mappers_plans_budgets.dart`). `plans.template_note` is a nullable
column. The Drift row models are regenerated through `build_runner`, never edited by hand.

Every `UpsertPlan` writes through
`planToRow(plan).toCompanion(true).copyWith(templateNote: Value(plan.template.note))`
(`app/lib/persistence/store/drift_store_writes.dart`). Only the `template_note` value is explicitly
present, so a null or whitespace-only note clears its SQL column on conflict updates while other
nullable plan columns keep their omission behavior. (tests `plan note persistence` in
`drift_ledger_store_test.dart`, noted and absent-note plan mapping tests in `mappers_test.dart`)

## Single budget limit

A `Budget` has one `Decimal limit`. The `budgets` table stores `id`, `category_id` (nullable) and
`limit_amount` `TEXT`; the column name avoids the SQL keyword `LIMIT`. `budgetFromRow` parses
`row.limitAmount` with `Decimal.parse` and `budgetToRow` writes `limit.toString()`
(`app/lib/persistence/mappers/mappers_plans_budgets.dart`). (tests in `schema_test.dart`)

## Schema reset

`schemaVersion` is a fresh `9` (`_freshSchemaVersion` in
`app/lib/persistence/database/ledger_database.dart`). The tables are `accounts`, `sub_pockets`,
`categories`, `entries`, `plans`, `budgets` and `store_meta`. A new database runs `createAll`. An
upgrade from any version below 9 does not migrate: `onUpgrade` lists every table in `sqlite_master`
(excluding `sqlite_%`), runs `DROP TABLE IF EXISTS` on each, and calls `createAll`, so the old data
is discarded and the app seeds again on first launch because `store_meta` is recreated empty. Row
models are regenerated through `build_runner`, never edited by hand. (tests in `schema_reset_test.dart`
and `schema_test.dart`)

## Schema snapshots

`app/drift_schemas/drift_schema_v<N>.json` is the drift snapshot of schema version `N`, dumped by
`dart run drift_dev schema dump lib/persistence/database/ledger_database.dart
drift_schemas/drift_schema_v<N>.json` from `app/`. The file name carries the version because
`schemaVersion` reads a constant that drift cannot parse. Version 9 is the baseline; no build below 9
was released, so the drop-all upgrade above stays for them and needs no snapshot. A schema change
bumps `schemaVersion`, dumps the new snapshot as a new file and adds a migration step for the
previous version. A snapshot already on the base branch is never edited, deleted or renamed: DATA-6
fails the check when one is, because a released snapshot is the only description of what is on users'
devices. `schema_snapshot_test.dart` fails when the tables and columns in code differ from the
snapshot of the current `schemaVersion`, which catches a column change that forgot the bump.

## Seeding

`seedIfFirstLaunch` is gated on `store_meta.has_seeded`, not database emptiness. It sets the flag,
enqueues the seed changes, and awaits `flushNow()`, with the flag update riding the same transaction
as the first flush so a crash before that save leaves the flag clear and reseeds cleanly. See
`ledger_runtime.md` §6 for the seed dataset.

## Known defects fixed in the port

- **`flushNow` early-return hole** - the port loops save cycles until everything pending at the call
  is committed instead of running one trailing flush that could early-return. Pinned by the required
  test
  `flushNowCoversBatchBufferedDuringInFlightSave` (`persistence.md` §8.1).
- **`failedWillRetry` scheduled nothing** - the port arms a timed retry at `retryBackoff` cadence
  that retries a normal flush cycle until success, keeping the save state `failedWillRetry` across
  failed timed cycles. Pinned by the required test
  `failedWillRetryEventuallyPersistsWhenStoreRecovers` (`persistence.md` §8.2).
- **`category_parent_id` is immutable on upsert** - an existing category's `parent_id` is never
  rewritten on upsert, matching Swift (parent fixed at creation). Pinned by the required test
  `categoryParentIDImmutableOnUpsert` (`persistence.md` §9).

## Schema constraints

- `app/lib/persistence/database/tables.dart`: one table is the sole owner of parentage, and pockets hold no back pointer. The category parent column has no foreign key because a category may outlive its parent. Money is stored as text because a float column would not round-trip.
- `app/lib/persistence/database/ledger_database.dart`: an upgrade wipes the old database rather than migrating it.

## Requirements

- `flushNow` is a barrier: everything enqueued before the call is on disk when it returns.
  (`ledger_store.dart`, `drift_ledger_store.dart` §4.5; `persistence_ordering_test.dart`)
- Batches are buffered in call order; coalescing keeps only the last change per row key `(_RowKind, id)`.
  (`drift_store_writes.dart:_coalesce`)
- Seeding is gated on `has_seeded`, not emptiness, and commits the flag atomically with the seed.
  (`persistence.md` §7)
- Deletes remove the row from SQLite and `load()` reads every remaining row.
  (`drift_store_writes.dart:_apply`, `drift_store_loading.dart:loadChanges`)
- Archived entries persist as `lifecycle = 1` and reload into `binnedEntries`; restore persists
  `lifecycle = 0`; purge deletes the row. (`drift_store_loading.dart:loadChanges`)
- A save that fails every attempt reports `failedWillRetry`, arms a timed retry, and leaves its
  pending batch unsaved until a cycle commits; a `flushNow` covering that batch then throws
  `PersistenceBarrierFailure`. (`drift_store_scheduling.dart:_runCycle`)
- A replace-all batch commits in one transaction and leaves `has_seeded` untouched; after a failed
  flush, the rollback batch coalesces with it so the disk returns to the original rows.
  (`drift_store_writes.dart:_coalesce`; `drift_ledger_store_test.dart`, group `replace batch`)
- An upgrade from any schema below 9 drops every table and recreates the fresh schema.
  (`ledger_database.dart:migration`; tests in `schema_reset_test.dart`)
