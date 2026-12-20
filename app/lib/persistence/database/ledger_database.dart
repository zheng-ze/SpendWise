import 'package:drift/drift.dart';
import 'package:spendwise/persistence/database/tables.dart';

part 'ledger_database.g.dart';

const _freshSchemaVersion = 9;

const _listTablesSql =
    "SELECT name FROM sqlite_master WHERE type='table' "
    "AND name NOT LIKE 'sqlite_%'";

@DriftDatabase(
  tables: [
    Accounts,
    SubPockets,
    Categories,
    Entries,
    Plans,
    Budgets,
    StoreMeta,
  ],
)
class LedgerDatabase extends _$LedgerDatabase {
  LedgerDatabase(super.executor);

  @override
  int get schemaVersion => _freshSchemaVersion;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async => m.createAll(),
    onUpgrade: (m, from, to) async {
      if (from >= _freshSchemaVersion) return;
      final rows = await m.database.customSelect(_listTablesSql).get();
      final drops = [
        for (final row in rows)
          m.database.customStatement(
            'DROP TABLE IF EXISTS "${row.read<String>('name')}"',
          ),
      ];
      await Future.wait(drops);
      await m.createAll();
    },
  );
}
