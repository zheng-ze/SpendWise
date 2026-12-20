import 'package:spendwise_lints/src/rules/banned_unbatched_writes.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/drift_rule_base.dart';

const _head = '''
class Db extends DatabaseConnectionUser {}
''';

@reflectiveTest
class BannedUnbatchedWritesTest extends DriftRuleTest {
  @override
  BannedUnbatchedWrites createRule() => BannedUnbatchedWrites();

  Future<void> test_reports_two_sequential_writes() async {
    await expectReportIn(driftStoreFile, '''
$_head
Future<void> f(Db db, Table table, Row row) async {
  await db.into(table).insert(row);
  await db.update(table).write(row);
}
''', 'db.into(table).insert(row)');
  }

  Future<void> test_reports_a_write_inside_a_loop() async {
    await expectReportIn(driftStoreFile, '''
$_head
Future<void> f(Db db, Table table, List<Row> rows) async {
  for (final row in rows) {
    await db.into(table).insert(row);
  }
}
''', 'db.into(table).insert(row)');
  }

  Future<void> test_reports_a_while_and_do_loop_write() async {
    await expectReportIn(driftStoreFile, '''
$_head
Future<void> f(Db db, Table table, Row row, bool again) async {
  while (again) {
    await db.delete(table).go();
  }
  do {
    again = false;
  } while (again);
}
''', 'db.delete(table).go()');
  }

  Future<void> test_reports_a_collection_for_write() async {
    await expectReportIn(driftStoreFile, '''
$_head
Future<List<int>> f(Db db, Table table, List<Row> rows) async {
  return [for (final row in rows) await db.into(table).insert(row)];
}
''', 'db.into(table).insert(row)');
  }

  Future<void> test_reports_a_write_helper_called_twice() async {
    await expectReportIn(
      driftStoreFile,
      '''
$_head
Future<void> save(Db db, Table table, Row row) async {
  await db.into(table).insert(row);
}
Future<void> f(Db db, Table table, Row row) async {
  await save(db, table, row);
  await save(db, table, row);
}
''',
      'save(db, table, row)',
      last: false,
    );
  }

  Future<void> test_reports_a_helper_that_calls_a_helper() async {
    await expectReportIn(driftStoreFile, '''
$_head
Future<void> save(Db db, Table table, Row row) async {
  await db.into(table).insert(row);
}
Future<void> saveBoth(Db db, Table table, Row row) async {
  await save(db, table, row);
}
Future<void> f(Db db, Table table, Row row) async {
  await saveBoth(db, table, row);
  await db.update(table).write(row);
}
''', 'saveBoth(db, table, row)');
  }

  Future<void> test_reports_a_write_after_an_early_return_guard() async {
    await expectReportIn(
      driftStoreFile,
      '''
$_head
Future<bool> remove(Db db, Table table) async =>
    await db.delete(table).go() > 0;
Future<void> f(Db db, Table table) async {
  if (await remove(db, table)) return;
  await remove(db, table);
}
''',
      'remove(db, table)',
      last: false,
    );
  }

  Future<void> test_reports_a_write_after_a_guard_that_throws() async {
    await expectReportIn(driftStoreFile, '''
$_head
Future<void> f(Db db, Table table, Row row, bool bad) async {
  await db.into(table).insert(row);
  if (bad) throw 0;
  await db.update(table).write(row);
}
''', 'db.into(table).insert(row)');
  }

  Future<void> test_reports_a_write_and_a_batch() async {
    await expectReportIn(driftStoreFile, '''
$_head
Future<void> f(Db db, Table table, Row row) async {
  await db.into(table).insert(row);
  await db.batch((batch) {});
}
''', 'db.into(table).insert(row)');
  }

  Future<void> test_reports_two_writes_in_a_closure() async {
    await expectReportIn(driftStoreFile, '''
$_head
Future<void> Function(Db, Table, Row) get f => (db, table, row) async {
  await db.into(table).insert(row);
  await db.update(table).write(row);
};
''', 'db.into(table).insert(row)');
  }

  Future<void> test_reports_two_writes_in_a_method() async {
    await expectReportIn(driftStoreFile, '''
$_head
class Store {
  Store(this.db, this.table);
  final Db db;
  final Table table;
  Future<void> save(Row row) async {
    await db.into(table).insert(row);
    await db.update(table).write(row);
  }
}
''', 'db.into(table).insert(row)');
  }

  Future<void> test_allows_one_write() async {
    await expectCleanIn(driftStoreFile, '''
$_head
Future<void> f(Db db, Table table, Row row) async {
  await db.into(table).insert(row);
}
''');
  }

  Future<void> test_allows_writes_inside_a_transaction() async {
    await expectCleanIn(driftStoreFile, '''
$_head
Future<void> f(Db db, Table table, Row row) async {
  await db.transaction(() async {
    await db.into(table).insert(row);
    await db.update(table).write(row);
  });
}
''');
  }

  Future<void> test_allows_a_loop_inside_a_transaction() async {
    await expectCleanIn(driftStoreFile, '''
$_head
Future<void> f(Db db, Table table, List<Row> rows) async {
  await db.transaction(() async {
    for (final row in rows) {
      await db.into(table).insert(row);
    }
  });
}
''');
  }

  Future<void> test_allows_a_write_in_each_switch_case() async {
    await expectCleanIn(driftStoreFile, '''
$_head
Future<void> f(Db db, Table table, Row row, int kind) async {
  switch (kind) {
    case 0:
      await db.into(table).insert(row);
    case 1:
      await db.update(table).write(row);
    default:
      await db.delete(table).go();
  }
}
''');
  }

  Future<void> test_allows_a_write_in_each_switch_expression_case() async {
    await expectCleanIn(driftStoreFile, '''
$_head
Future<int> f(Db db, Table table, Row row, int kind) => switch (kind) {
  0 => db.into(table).insert(row),
  _ => db.delete(table).go(),
};
''');
  }

  Future<void> test_allows_a_write_in_each_if_branch() async {
    await expectCleanIn(driftStoreFile, '''
$_head
Future<void> f(Db db, Table table, Row row, bool fresh) async {
  if (fresh) {
    await db.into(table).insert(row);
  } else {
    await db.update(table).write(row);
  }
}
''');
  }

  Future<void> test_allows_a_write_in_each_conditional_branch() async {
    await expectCleanIn(driftStoreFile, '''
$_head
Future<int> f(Db db, Table table, Row row, bool fresh) => fresh
    ? db.into(table).insert(row)
    : db.delete(table).go();
''');
  }

  Future<void> test_allows_a_write_in_each_if_element_branch() async {
    await expectCleanIn(driftStoreFile, '''
$_head
Future<List<int>> f(Db db, Table table, Row row, bool fresh) async => [
  if (fresh) await db.into(table).insert(row) else await db.delete(table).go(),
];
''');
  }

  Future<void> test_allows_a_single_write_after_an_early_return() async {
    await expectCleanIn(driftStoreFile, '''
$_head
Future<void> f(Db db, Table table, Row row, bool skip) async {
  if (skip) return;
  await db.into(table).insert(row);
}
''');
  }

  Future<void> test_allows_a_helper_that_wraps_its_writes() async {
    await expectCleanIn(driftStoreFile, '''
$_head
Future<void> replaceAll(Db db, Table table, Row row) async {
  await db.transaction(() async {
    await db.delete(table).go();
    await db.into(table).insert(row);
  });
}
Future<void> f(Db db, Table table, Row row) async {
  await replaceAll(db, table, row);
}
''');
  }

  Future<void> test_allows_a_batch() async {
    await expectCleanIn(driftStoreFile, '''
$_head
Future<void> f(Db db) async {
  await db.batch((batch) {});
}
''');
  }

  Future<void> test_allows_a_non_drift_insert() async {
    await expectCleanIn(driftStoreFile, '''
class Log {
  Future<int> insert(int value) async => value;
  Future<int> write(int value) async => value;
}
Future<void> f(Log log, Table table) async {
  await log.insert(1);
  await log.write(2);
}
''');
  }

  Future<void> test_ignores_files_outside_the_checked_roots() async {
    await expectCleanIn(outsideFile, '''
$_head
Future<void> f(Db db, Table table, Row row) async {
  await db.into(table).insert(row);
  await db.update(table).write(row);
}
''');
  }
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedUnbatchedWritesTest);
  });
}
