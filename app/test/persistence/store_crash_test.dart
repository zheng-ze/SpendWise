import 'package:domain/domain.dart';
import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/persistence/database/ledger_database.dart'
    hide Account, Entry;
import 'package:spendwise/persistence/store/drift_ledger_store.dart';
import 'package:test_support/test_support.dart';

import '../support/ledger_database_file.dart';
import '../support/persistence_ordering/gated_saves.dart';
import '../support/persistence_ordering/ordering_rules.dart';
import '../support/persistence_ordering/virtual_clock.dart';

const _storedEntries = 200;
const _importedEntries = 600;
const _notePadding = 200;
const _noteFill = 'n';
final String _storedAccountID = testId(1);
final String _importedAccountID = testId(2);
final String _storedCategoryID = testId(3);
final String _importedCategoryID = testId(4);
const _smallCacheSql = 'PRAGMA cache_size = 1';

typedef _BatchBuilder = List<LedgerChange> Function(LedgerState stored);

typedef _Batch = ({String name, _BatchBuilder build});

typedef _Disk = ({
  LedgerDatabaseFile file,
  GatedSaves gate,
  LedgerDatabase db,
  DriftLedgerStore store,
});

LedgerState _ledger({
  required String accountID,
  required String categoryID,
  required int entries,
  required String label,
}) {
  final state = LedgerState()
    ..addAccount(testAccount(id: accountID, name: '$label account'))
    ..addCategory(testCategory(id: categoryID, name: '$label category'));
  final note = _noteFill * _notePadding;
  for (var i = 0; i < entries; i++) {
    state.addEntry(
      Entry(
        date: DateTime.utc(2026, 3, 14),
        amount: Decimal.fromInt(-i - 1),
        name: '$label $i',
        sourceID: accountID,
        categoryID: categoryID,
        note: note,
      ),
    );
  }
  return state;
}

List<LedgerChange> _editEveryEntry(LedgerState stored) => [
  for (final entry in stored.entries.values)
    UpsertEntry(
      testEntry(
        id: entry.id,
        sourceID: entry.sourceID,
        categoryID: entry.categoryID,
        name: 'edited ${entry.name}',
      ),
    ),
];

List<LedgerChange> _importReplace(LedgerState stored) => stored.replaceContents(
  _ledger(
    accountID: _importedAccountID,
    categoryID: _importedCategoryID,
    entries: _importedEntries,
    label: 'imported',
  ),
);

Future<LedgerState> _loaded(LedgerDatabase db) => DriftLedgerStore(db).load();

LedgerDatabase _database(QueryExecutor executor) {
  final db = LedgerDatabase(executor);
  addTearDown(db.close);
  return db;
}

Future<void> _commit(_Disk disk, List<LedgerChange> changes) async {
  disk.store.enqueue(changes);
  final saved = disk.store.flushNow();
  await pumpEventQueue();
  disk.gate.succeed();
  await saved;
}

Future<_Disk> _diskWithStoredLedger() async {
  final file = LedgerDatabaseFile.create();
  addTearDown(file.delete);
  final gate = GatedSaves(gate: GatePoint.beforeCommit);
  final db = _database(file.open().interceptWith(gate));
  final store = DriftLedgerStore(db, armTimer: VirtualClock().arm);
  final disk = (file: file, gate: gate, db: db, store: store);
  final stored = _ledger(
    accountID: _storedAccountID,
    categoryID: _storedCategoryID,
    entries: _storedEntries,
    label: 'stored',
  );
  await _commit(disk, LedgerState().replaceContents(stored));
  await db.customStatement(_smallCacheSql);
  return disk;
}

void main() {
  final batches = <_Batch>[
    (name: 'an edit of every entry', build: _editEveryEntry),
    (name: 'an import replace', build: _importReplace),
  ];

  for (final batch in batches) {
    test('a crash mid-commit during ${batch.name} loads the previous '
        'ledger', () async {
      final disk = await _diskWithStoredLedger();
      final previous = await _loaded(disk.db);
      final changes = batch.build(await disk.store.load());
      final untouched = disk.file.readBytes();

      disk.store.enqueue(changes);
      final saving = disk.store.flushNow();
      await pumpEventQueue();

      expect(disk.gate.isWaiting, isTrue);
      expect(disk.file.readBytes(), isNot(untouched));
      expect(disk.file.hasJournal, isTrue);
      final crashed = disk.file.copy();
      disk.gate.succeed();
      await saving;
      final reopened = await _loaded(_database(crashed.open()));
      expect(sameContents(reopened, previous), isTrue);
    });

    test('a crash after committing ${batch.name} loads the new '
        'ledger', () async {
      final disk = await _diskWithStoredLedger();
      final previous = await _loaded(disk.db);
      final expected = await disk.store.load();
      final changes = batch.build(await disk.store.load());
      expected.apply(changes);

      await _commit(disk, changes);
      final crashed = disk.file.copy();

      final reopened = await _loaded(_database(crashed.open()));
      expect(sameContents(reopened, previous), isFalse);
      expect(sameContents(reopened, expected), isTrue);
    });
  }
}
