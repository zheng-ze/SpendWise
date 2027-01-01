# Money Manager Import

Last reconciled: 2027-01-01

## Feature overview

Settings has an "Import from Money Manager" row in its Data section. The user picks an `.xlsx`
export, confirms a destructive replacement, and the whole ledger (accounts, pockets, entries,
categories, budgets, plans and the recycle bin) is replaced by the imported ledger in one commit.
Any invalid row or unreadable file lists its errors and leaves the ledger unchanged, in memory and
on disk. Display preferences are kept. A successful import shows no success message. The Settings
side (row, ViewModel state, Flow steps) is also described in `settings-ui.md`.

## Key files

- `app/lib/boot/import_file_picker.dart` - the picker seam, `ImportFilePicker`
  (`Future<Uint8List?> pick()`).
- `app/lib/import/import_file_picker_service.dart` - the default `FileSelectorImportFilePicker` and
  the `excelWorkbookTypeGroup`.
- `app/lib/boot/money_manager_import.dart` - the `MoneyManagerImport` interface, the sealed
  `ImportOutcome` and the sealed `MoneyManagerImportError` hierarchy.
- `app/lib/import/xlsx/xlsx_reader.dart`, `xlsx_sheet.dart` - `XlsxReader.read` returns an
  `XlsxSheet` (rows of raw cell text plus `date1904`) or throws `XlsxReadFailure`.
- `app/lib/import/money_manager/money_manager_records.dart` - `parseMoneyManagerSheet` and
  `MoneyManagerRow`.
- `app/lib/import/money_manager/money_manager_ledger_builder.dart` - `buildMoneyManagerLedger`.
- `app/lib/import/money_manager/money_manager_importer.dart` - `MoneyManagerImporter`, which
  implements `MoneyManagerImport`, `ImportBuildRunner`, `isolateImportBuildRunner` and
  `syncImportBuildRunner`.
- `app/lib/boot/import_providers.dart` - `moneyManagerImporterProvider` and
  `importFilePickerProvider`, declared over the two interfaces.
- `app/lib/boot/app_bindings.dart` - binds both. The importer is built from `ledgerProvider` and
  `persistenceProcessorProvider` and is null until both exist. `appBindings(picker:)` takes the
  picker, so a test passes a fake there or overrides `importFilePickerProvider`.
- `app/lib/ui/settings/settings_root_view_model.dart`, `settings_flow.dart`,
  `settings_root_screen.dart`, `import_errors_sheet.dart`, `import_error_text.dart` - the UI side.
- `packages/domain/lib/src/ledger_state/mutators/ledger_state_replace.dart` and
  `app/lib/ledger/ledger.dart`, `ledger_locked.dart` - `LedgerState.replaceContents`,
  `Ledger.runExclusive` and `LedgerLocked`.
- `app/lib/ui/settings/import_progress_dialog.dart`, `app/lib/ui/common/feedback/dialog_card.dart` -
  the blocking progress and success dialog.
- `app/macos/Runner/DebugProfile.entitlements`, `Release.entitlements` - the file-read entitlement.
- `app/test/support/xlsx_fixture.dart` - builds synthetic `.xlsx` bytes for the tests; the real
  export is never committed.

## Module interactions

1. **Row.** `_ImportRow` in `settings_root_screen.dart` calls `requestImport` on
   `SettingsRootNotifier`. The row is disabled unless `importStatus` is `idle` and shows an
   `InlineSpinner` while `running`.
2. **Pick.** `requestImport` is ignored unless the status is `idle`, then sets `picking` and emits
   `ImportFileRequested`. `SettingsFlow._pickImportFile` reads the notifier and
   `importFilePickerProvider` before awaiting, calls `pick()`, and reports the raw result through
   `applyPickedFile(bytes:)` or `applyPickedFile(pickerError:)`.
   `FileSelectorImportFilePicker` calls `openFile` with `excelWorkbookTypeGroup` (extension `xlsx`,
   the OOXML spreadsheet MIME type and UTI) and reads the file bytes.
3. **Confirm.** Picked bytes are kept in the ViewModel, which takes `ref.keepAlive()`, the status
   becomes `confirming`, and `ImportConfirmationRequested` makes `SettingsFlow._confirmImport` call
   `showDestructiveConfirmation` (title "Replace all data?", confirm label "Replace",
   `awaitExit: false`). The Flow passes the result to `applyImportConfirmed` as soon as the dialog
   pops, without waiting for its exit animation, so no tap can land between "Replace" and the lock.
   It captures the root navigator before awaiting, so a layout change that remounts `SettingsFlow`
   does not drop the answer. Cancel or dismissal drops the bytes and returns to `idle`.
4. **Run.** `applyImportConfirmed(true)` sets `running` and calls `MoneyManagerImport.run` through
   `_runImport` (an `Exception` becomes `ImportFailedUnexpectedly`, and an `Error` shows the same
   message before it propagates), which locks the
   ledger before its first await. In the same turn the Flow pushes `showImportProgressDialog` on the
   root navigator. The dialog watches `importStatus`: "Importing…" with a spinner while `running`,
   "Import complete" with OK on `succeeded`, and it removes its own route on any other status.
   Back, Esc and outside taps do nothing (`PopScope` and `showConfirmation(blocking: true)`), and the
   dim covers the open-layout rail too. OK calls `dismissImportSuccess`, which returns to `idle` and
   releases the keep-alive link. A failure stores `importErrorMessages` (`import_error_text.dart`)
   in `importErrors`, returns to `idle`, emits `ImportErrorsRequested`, and keeps the link open until
   `dismissImportErrors`.
5. **Errors sheet.** `SettingsFlow._showImportErrors` opens `showImportErrorsSheet` (an `AppSheet`
   titled "Couldn't import" with a list of messages and no Cancel) and calls
   `dismissImportErrors` when it closes.
6. **No held step.** `ImportErrorsRequested` is fire-and-forget. A step emitted while no
   `SettingsFlow` listens is dropped, so import errors that arrive after Settings unmounts are not
   shown when Settings reopens.

## Import pipeline

`MoneyManagerImporter.run` returns a sealed `ImportOutcome`: `ImportSucceeded`
(no data),
`ImportRejected(errors)`, `ImportSaveFailed`, or `ImportFailedUnexpectedly`.

1. **Read and build off the main isolate.** The injected `ImportBuildRunner` runs
   `readAndBuildMoneyManagerLedger`. The default `isolateImportBuildRunner` uses `Isolate.run` and
   must not capture the calling instance. Tests pass `syncImportBuildRunner`.
2. **Read.** `XlsxReader` opens the zip with `archive` and the XML with `xml`. It first rejects a
   non-xlsx file explicitly: the bytes must start with the zip signature `PK\x03\x04`
   (`_requireZipSignature`), and `[Content_Types].xml` must declare `/xl/workbook.xml` with the
   workbook main content type (`_requireWorkbookContentType`), so macro-enabled workbooks and other
   OOXML packages are rejected. It then finds the sheet by resolving the first `<sheet>` through
   `xl/_rels/workbook.xml.rels` (a relative or `/`-absolute target), matching elements in any XML
   namespace so namespace-prefixed sheets read, and keeps every cell as raw text (shared strings,
   `inlineStr`, `str` and numbers). Cells are placed by the column letters of their `r` reference so
   a gap becomes an empty cell, and rows are placed by their `r` attribute: a skipped row becomes an
   empty list, so list position + 1 is the sheet row. Before allocating, `_readRows` and `_column`
   reject a row above 1048576 or a column above 16384, and `_readRow` rejects a sheet that expands
   to more than 10,000,000 cells (`XlsxReader(maxCells:)`, default `_defaultMaxCells`). Every
   malformed-input path ends in `XlsxReadFailure`, including a non-integer or out-of-range
   shared-string index and any other thrown object. `readAndBuildMoneyManagerLedger` turns it into
   `ImportBuildRejected([UnreadableFile()])`.
3. **Parse.** `parseMoneyManagerSheet` requires the exact header row `_expectedHeaders`: the 12
   columns Date, Account, Category, Subcategory, Note, SGD, Income/Expense, Tag, Description,
   Amount, Currency, Account, in that order. Header names are trimmed and trailing empty header
   cells are ignored (`_trimmedHeader`). A missing name gives `MissingColumns` (`_missingHeaders`);
   any other deviation, such as a wrong order or an extra column, gives `UnexpectedColumns`
   (`_isExpectedHeader`). A sheet with only a header gives `NoRows`. Data columns are read at fixed
   indexes (`_dateColumn` through `_currencyColumn`), not by name lookup. Every row is checked and
   all row errors are collected before any build (`InvalidDate`, `MissingAccount`,
   `MissingCategory`, `MissingDestination`, `UnsupportedType`, `InvalidAmount`,
   `UnsupportedCurrency`), each carrying the 1-based sheet row. The type must be `Expense`,
   `Income` or `Transfer-Out`, and the currency must be `SGD`.
4. **Amount.** The Amount cell is parsed as text with `Decimal.tryParse`. It must be greater than
   zero and have at most two decimal places (`_maxAmountScale`).
5. **Date.** The serial is parsed as a `Decimal`, floored to the whole day `n`, and mapped to
   `DateTime.utc(1899, 12, 30 + n)`, or `DateTime.utc(1904, 1, 1 + n)` when `date1904` is set. The
   day must lie in `1` to the last valid day, 9999-12-31: serial 2958465 for the 1900 epoch
   (`_maxSerialDay1900`) and 2957003 for the 1904 epoch (that value minus `_daysBetweenEpochs`).
   Any other serial reports `InvalidDate` with the row number instead of throwing. `Entry`
   normalizes the date with `startOfDayUtc`.
6. **Build.** `buildMoneyManagerLedger` fills a fresh `LedgerState` through the real mutators
   (`addAccount`, `addCategory`, `addEntry`), with ids from an injected `String Function() newID`
   that defaults to the domain `newID`.
   - Accounts are created once per exact trimmed name, in first-seen order, as `AccountType.other`
     with default flags. No pockets are created.
   - Categories are keyed by (kind, parent, name) and created once with symbol `tag`, colour
     `#007AFF` and `includeInAnalysis: true`. A non-empty Subcategory creates a child, and the entry
     books to the child.
   - An Expense row becomes a negative entry from its account with no destination, an Income row a
     positive entry, and a Transfer-Out row a positive entry whose destination is the account named
     by the Category column, with no category.
   - The entry name is the Note, else the Subcategory, else the Category, or `Transfer to <name>`
     for a transfer. The Description becomes the entry note.
7. **Replace.** Back on the main isolate, `run` takes a snapshot of the current state (a new
   `LedgerState` over the same six maps) and replaces the ledger through the `LedgerReplace`
   callback of `Ledger.runExclusive`, with no await between them. Any throw before this point, including from the builder, the runner or an
   invariant check inside `replaceContents`, returns `ImportFailedUnexpectedly` with the ledger
   revision unchanged.
8. **Save and roll back.** `_save` awaits `flush`, which is `PersistenceProcessor.flush` and so
   `store.flushNow`. If the flush throws, `run` replaces the ledger with the snapshot and returns
   `ImportSaveFailed`. Memory is restored at once, and the persistence rollback batch brings the
   disk back to the original (see `persistence.md`, "Replace-all batches and rollback").

## Domain and ledger replacement

`LedgerState.replaceContents(replacement)` (`ledger_state_replace.dart`) validates first with
`replacement.assertInvariants()`, so an invalid replacement throws and leaves the receiver
unchanged. It then builds the changes: deletes for every current row (budgets, plans, active and
binned entries, categories, money sources), followed by upserts for every replacement row (accounts,
pockets, parent categories before children, active entries, binned entries, plans, budgets). It
applies them with `apply`, resets `_lifecycleAtLastCheck` to null so an id shared with an old row
does not trip the one-way lifecycle check, and returns the changes. Replacing an empty ledger with
an empty one returns `[]`.

The replace callback applies it as one batch, one revision bump, one bus publication
and one listener notification. An empty change list publishes nothing and keeps the revision.

## Ledger lock

`Ledger.runExclusive(body)` locks the ledger for the whole of `MoneyManagerImporter.run`: build,
replace, save and rollback. It hands `body` the only way to replace the contents, and releases the
lock when `body` returns or throws. While locked:

- every command except `resolvePlans` throws `LedgerLocked` and changes nothing, and a second `runExclusive` fails the same
  way;
- `resolvePlans` returns no changes and is run once, with the latest `now`, in a microtask after
  release, so a failure there cannot change the import's outcome. A disposed ledger skips it.

The replace callback is refused after release.

## macOS entitlement

The macOS app is sandboxed, so `DebugProfile.entitlements` and `Release.entitlements` both carry
`com.apple.security.files.user-selected.read-only`. Without it the picker returns a file the app
cannot read. iOS and Android need no entries. `file_selector` is the pubspec dependency; `archive`
and `xml` are the pure-Dart parsing dependencies (`app/pubspec.yaml`).

## Gotchas and invariants

- **Display preferences are kept.** The import touches only the ledger and `store_meta` is not
  written, so `has_seeded` stays set and a wiped ledger is not re-seeded.
- **Success has no message text.** `importErrorMessages` returns an empty list for
  `ImportSucceeded`, and the progress dialog shows "Import complete".
- **Accounts are the union** of the Account column and the Category values of Transfer-Out rows
  (`_LedgerBuilder._accountID` is used for both), so a destination-only account is created too.
- **Other once per kind.** Categories are keyed by kind, so "Other" exists once as an expense root
  and once as an income root, never twice for one kind.
- **Amount column as text.** The reader never converts cells to numbers, and `Decimal.tryParse`
  reads the text, so no `double` is involved. An Expense text such as `2.0` is stored negated.
- **The dimension reference is ignored.** `XlsxReader` reads the `<row>` elements and never
  `<dimension ref>`, because the real export declares `A1` for a sheet of more than a thousand rows.
- **The second Account column is validated but unused.** The export header repeats "Account" at
  the last position, and `_expectedHeaders` requires it there. Rows read only the first Account
  column (`_accountColumn`), and the SGD and Tag columns are validated but not read either.
- **Errors survive leaving Settings as state only.** The keep-alive link is held until
  `dismissImportErrors`, and `applyPickedFile` returns early when `ref.mounted` is false. The sheet
  is not shown again on reopen.
- **The save notice can follow a failed save.** The Overview save notice can appear alongside the
  "Couldn't save the import" message until the timed retry commits the net result.
- **An import is fully old or fully new after a crash**, because the replace batch commits in one
  transaction. See `persistence.md`, "Ordering rules".
- **Debug builds are slower.** With asserts enabled, every mutator runs the full invariant sweep
  after it applies, and release builds skip it. In a measurement of `buildMoneyManagerLedger` on
  1057 synthetic rows (19 accounts, 22 categories), a run with asserts enabled took 184 ms and a
  run without asserts took 17 ms. At export size this cost is not a practical problem, and the
  build runs inside the isolate, off the main isolate.
- `money_manager_importer.dart`: the ledger lock keeps every other write out from the first await to the
  outcome, and a save that throws anything, `Error` included, rolls back in a `finally`.
- `xlsx_reader.dart`: `archive` and `xml` throw many unrelated types. Every one surfaces as `XlsxReadFailure` with the cause kept.
- `app/lib/ui/settings/settings_root_view_model.dart`: the picker future can complete after the Settings screen is gone. A throwing importer must not leave the status stuck on running. `settings_flow.dart` reports a plugin failure such as `PlatformException` to the view model as a picker error.

## Requirements

- A valid file replaces the whole ledger in one batch and one revision bump; an invalid or
  unreadable file changes nothing. (`money_manager_importer.dart`, `ledger_state_replace.dart`)
- Row validation collects every error with its sheet row before building.
  (`money_manager_records.dart`: `parseMoneyManagerSheet`)
- A failed save restores the pre-import ledger in memory and on disk, and reports
  `ImportSaveFailed`. (`MoneyManagerImporter._save`; `app/test/persistence/drift_ledger_store_test.dart`
  group `replace batch`)
- Only one import runs at a time: a request while the status is not `idle` is ignored.
  (`SettingsRootNotifier.requestImport`)
- Imported money is `Decimal`, ids are lowercase uuids, and dates are UTC midnight of the exported
  calendar day. (`money_manager_records.dart`, `money_manager_ledger_builder.dart`)
