import 'package:domain/domain.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/persistence/database/ledger_database.dart';
import 'package:spendwise/persistence/store/drift_ledger_store.dart';
import 'package:test_support/test_support.dart';

const _freshVersion = 9;
const _legacyVersion = 8;

const _ledgerTables = {
  'accounts',
  'sub_pockets',
  'categories',
  'entries',
  'plans',
  'budgets',
};

const Set<String> _freshTables = {..._ledgerTables, 'store_meta'};

const _createLegacyAccounts =
    'CREATE TABLE accounts (id TEXT NOT NULL PRIMARY KEY, name TEXT NOT NULL, '
    'legacy_blob BLOB NOT NULL, lifecycle INTEGER NOT NULL)';
const _insertLegacyAccount =
    'INSERT INTO accounts (id, name, legacy_blob, lifecycle) '
    "VALUES ('a1', 'old', x'00', 0)";
const _createLegacyStoreMeta =
    'CREATE TABLE store_meta (id INTEGER NOT NULL PRIMARY KEY, '
    'legacy_flag TEXT NOT NULL, has_seeded INTEGER NOT NULL DEFAULT 0)';

const List<String> _legacyStatements = [
  'CREATE TABLE legacy_extra (id INTEGER PRIMARY KEY, note TEXT)',
  "INSERT INTO legacy_extra (id, note) VALUES (1, 'old')",
  _createLegacyAccounts,
  _insertLegacyAccount,
  _createLegacyStoreMeta,
  "INSERT INTO store_meta (id, legacy_flag, has_seeded) VALUES (0, 'x', 1)",
  'PRAGMA user_version = $_legacyVersion',
];

void main() {
  Future<Set<String>> tableNames(LedgerDatabase db) async {
    final rows = await db
        .customSelect(
          "SELECT name FROM sqlite_master WHERE type='table' "
          "AND name NOT LIKE 'sqlite_%'",
        )
        .get();
    return {for (final row in rows) row.read<String>('name')};
  }

  Future<Set<String>> columnNames(LedgerDatabase db, String table) async {
    final rows = await db.customSelect('PRAGMA table_info($table)').get();
    return {for (final row in rows) row.read<String>('name')};
  }

  Future<int> userVersion(LedgerDatabase db) async {
    final row = await db.customSelect('PRAGMA user_version').getSingle();
    return row.read<int>('user_version');
  }

  LedgerDatabase track(LedgerDatabase database) {
    addTearDown(database.close);
    return database;
  }

  LedgerDatabase openLegacyDatabase() => LedgerDatabase(
    NativeDatabase.memory(
      setup: (raw) {
        for (final statement in _legacyStatements) {
          raw.execute(statement);
        }
      },
    ),
  );

  List<LedgerChange> seedChanges() => [
    UpsertAccount(testAccount(id: 'a1', name: 'wallet')),
    UpsertEntry(
      testEntry(id: 'e1', sourceID: 'a1', date: DateTime.utc(2026, 3, 14)),
    ),
  ];

  test('a fresh open creates exactly the ledger tables at version 9', () async {
    final db = track(LedgerDatabase(NativeDatabase.memory()));

    expect(await tableNames(db), _freshTables);
    expect(await userVersion(db), _freshVersion);
  });

  test('a v8 database opens to the fresh schema with no old data', () async {
    final db = track(openLegacyDatabase());

    expect(await tableNames(db), _freshTables);
    expect(await columnNames(db, 'accounts'), isNot(contains('legacy_blob')));
    expect(await columnNames(db, 'store_meta'), {'id', 'has_seeded'});
    expect(await userVersion(db), _freshVersion);
    for (final table in _ledgerTables) {
      final count = db.customSelect('SELECT COUNT(*) AS c FROM $table');
      expect((await count.getSingle()).read<int>('c'), 0, reason: table);
    }
  });

  test('a reset v8 database seeds again on first launch', () async {
    final db = track(openLegacyDatabase());
    final store = DriftLedgerStore(db);
    await store.start();

    await store.seedIfFirstLaunch(seedChanges());

    final state = await store.load();
    expect(state.entries.keys.toSet(), {'e1'});
    expect(state.moneySources.keys.toSet(), {'a1'});
  });
}
