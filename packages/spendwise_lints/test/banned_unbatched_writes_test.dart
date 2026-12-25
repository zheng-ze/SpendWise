import 'package:spendwise_lints/src/rules/banned_unbatched_writes.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/drift_rule_base.dart';

const _head = '''
class Db extends DatabaseConnectionUser {}
''';

const _statementCalls = {
  'insert': 'db.into(table).insert(row)',
  'insertReturning': 'db.into(table).insertReturning(row)',
  'insertReturningOrNull': 'db.into(table).insertReturningOrNull(row)',
  'insertOnConflictUpdate': 'db.into(table).insertOnConflictUpdate(row)',
  'insertFromSelect': 'db.into(table).insertFromSelect(row)',
  'write': 'db.update(table).write(row)',
  'writeReturning': 'db.update(table).writeReturning(row)',
  'replace': 'db.update(table).replace(row)',
  'go': 'db.delete(table).go()',
  'goAndReturn': 'db.delete(table).goAndReturn()',
  'delete': 'db.delete(table).delete(row)',
  'deleteReturning': 'db.delete(table).deleteReturning(row)',
  'batch': 'db.batch((batch) {})',
};

const _shortcutCalls = {
  'insertOne': 'info.insertOne(row)',
  'insertAll': 'info.insertAll([row])',
  'insertOnConflictUpdate': 'info.insertOnConflictUpdate(row)',
  'insertReturning': 'info.insertReturning(row)',
  'insertReturningOrNull': 'info.insertReturningOrNull(row)',
  'replaceOne': 'info.replaceOne(row)',
  'deleteOne': 'info.deleteOne(row)',
  'deleteWhere': 'info.deleteWhere((t) => true)',
  'deleteAll': 'info.deleteAll()',
};

const _repeatingCalls = {
  'map': 'rows.map((row) => db.into(table).insert(row))',
  'forEach': 'rows.forEach((row) { db.into(table).insert(row); })',
  'expand': 'rows.expand((row) => [db.into(table).insert(row)])',
  'fold': 'rows.fold(0, (sum, row) { db.into(table).insert(row); return 0; })',
  'reduce': 'rows.reduce((a, row) { db.into(table).insert(row); return a; })',
  'where': 'rows.where((row) { db.into(table).insert(row); return true; })',
  'any': 'rows.any((row) { db.into(table).insert(row); return true; })',
  'every': 'rows.every((row) { db.into(table).insert(row); return true; })',
  'asyncMap': 'events.asyncMap((row) => db.into(table).insert(row))',
  'asyncExpand':
      'events.asyncExpand((row) { db.into(table).insert(row); return null; })',
  'mapForEach': 'keyed.forEach((key, row) { db.into(table).insert(row); })',
  'listGenerate': 'List.generate(3, (i) => db.delete(table).go())',
};

String _repeating(String call) =>
    '''
$_head
extension IterableStubs<T> on Iterable<T> {
  T reduce(T Function(T, T) combine) => throw 0;
  bool any(bool Function(T) test) => throw 0;
  bool every(bool Function(T) test) => throw 0;
  S fold<S>(S initial, S Function(S, T) combine) => throw 0;
  Iterable<S> expand<S>(Iterable<S> Function(T) convert) => throw 0;
}
extension StreamStubs<T> on Stream<T> {
  Stream<S> asyncMap<S>(S Function(T) convert) => throw 0;
  Stream<S> asyncExpand<S>(Stream<S>? Function(T) convert) => throw 0;
}
void f(Db db, Table table, List<Row> rows, Stream<Row> events,
    Map<int, Row> keyed) {
  $call;
}
''';

const _futureLoops = {
  'forEach': 'Future.forEach(rows, (row) => db.into(table).insert(row))',
  'doWhile': 'Future.doWhile(() => db.into(table).insert(row))',
};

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
    await expectReportIn(driftStoreFile, '''
$_head
Future<void> save(Db db, Table table, Row row) async {
  await db.into(table).insert(row);
}
Future<void> f(Db db, Table table, Row row) async {
  await save(db, table, row);
  await save(db, table, row);
}
''', 'save(db, table, row)');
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
    await expectReportIn(driftStoreFile, '''
$_head
Future<bool> remove(Db db, Table table) async =>
    await db.delete(table).go() > 0;
Future<void> f(Db db, Table table) async {
  if (await remove(db, table)) return;
  await remove(db, table);
}
''', 'remove(db, table)');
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

  Future<void> test_reports_every_statement_write() async {
    for (final MapEntry(:key, :value) in _statementCalls.entries) {
      await expectReportIn(storeFileFor('statement_$key'), '''
$_head
Future<void> f(Db db, Table table, Row row) async {
  await $value;
  await db.into(table).insert(row);
}
''', value);
    }
  }

  Future<void> test_reports_every_table_shortcut_write() async {
    for (final MapEntry(:key, :value) in _shortcutCalls.entries) {
      await expectReportIn(storeFileFor('shortcut_$key'), '''
$_head
Future<void> f(Db db, TableInfo<Table, Row> info, Row row) async {
  await $value;
  await db.batch((batch) {});
}
''', value);
    }
  }

  Future<void> test_allows_one_insert_all() async {
    await expectCleanIn(driftStoreFile, '''
$_head
Future<void> f(TableInfo<Table, Row> info, List<Row> rows) async {
  await info.insertAll(rows);
}
''');
  }

  Future<void> test_allows_a_shortcut_name_on_another_type() async {
    await expectCleanIn(driftStoreFile, '''
class Cache {
  Future<void> deleteAll() async {}
}
Future<void> f(Cache cache, Table table) async {
  await cache.deleteAll();
  await cache.deleteAll();
}
''');
  }

  Future<void> test_reports_a_write_in_every_repeating_callback() async {
    for (final MapEntry(:key, :value) in _repeatingCalls.entries) {
      final write = value.contains('delete(table)')
          ? 'db.delete(table).go()'
          : 'db.into(table).insert(row)';
      await expectReportIn(
        storeFileFor('repeating_$key'),
        _repeating(value),
        write,
      );
    }
  }

  Future<void> test_reports_a_write_in_every_future_loop() async {
    for (final MapEntry(:key, :value) in _futureLoops.entries) {
      await expectReportIn(storeFileFor('future_$key'), '''
$_head
class Future {
  static void forEach(Object rows, Object? Function(Row row) action) {}
  static void doWhile(Object? Function() action) {}
}
void f(Db db, Table table, List<Row> rows, Row row) {
  $value;
}
''', 'db.into(table).insert(row)');
    }
  }

  Future<void> test_reports_a_write_in_an_iterable_generator() async {
    await expectReportIn(driftStoreFile, '''
$_head
class Iterable {
  Iterable.generate(int count, Object? Function(int index) action);
}
void f(Db db, Table table) {
  Iterable.generate(3, (i) => db.delete(table).go());
}
''', 'db.delete(table).go()');
  }

  Future<void> test_reports_a_mapped_helper_tear_off() async {
    await expectReportIn(
      driftStoreFile,
      '''
$_head
class Store {
  Store(this.db, this.table);
  final Db db;
  final Table table;
  Future<void> save(Row row) async {
    await db.into(table).insert(row);
  }
  Future<void> saveEach(List<Row> rows) => Future.wait(rows.map(save));
}
''',
      'save',
      last: true,
    );
  }

  Future<void> test_reports_a_qualified_helper_tear_off() async {
    await expectReportIn(driftStoreFile, '''
$_head
class Store {
  Store(this.db, this.table);
  final Db db;
  final Table table;
  Future<void> save(Row row) async {
    await db.into(table).insert(row);
  }
  Future<void> saveEach(List<Row> rows) => Future.wait(rows.map(this.save));
}
''', 'this.save');
  }

  Future<void> test_reports_a_drift_write_tear_off() async {
    await expectReportIn(driftStoreFile, '''
$_head
Future<void> f(Db db, Table table, List<Row> rows) =>
    Future.wait(rows.map(db.into(table).insert));
''', 'db.into(table).insert');
  }

  Future<void> test_reports_two_writes_in_a_repeated_callback_once() async {
    await expectReportIn(driftStoreFile, '''
$_head
void f(Db db, Table table, List<Row> rows) {
  rows.forEach((row) {
    db.into(table).insert(row);
    db.update(table).write(row);
  });
}
''', 'db.into(table).insert(row)');
  }

  Future<void> test_reports_two_writes_in_a_constructor() async {
    await expectReportIn(driftStoreFile, '''
$_head
class Store {
  Store(Db db, Table table, Row row) {
    db.into(table).insert(row);
    db.update(table).write(row);
  }
}
''', 'db.into(table).insert(row)');
  }

  Future<void> test_allows_repeated_writes_in_a_transaction() async {
    await expectCleanIn(driftStoreFile, '''
$_head
Future<void> f(Db db, Table table, List<Row> rows) async {
  await db.transaction(() async {
    await Future.wait(rows.map((row) => db.into(table).insert(row)));
    rows.forEach((row) {
      db.into(table).insert(row);
      db.update(table).write(row);
    });
  });
}
''');
  }

  Future<void> test_allows_repeated_batch_calls() async {
    await expectCleanIn(driftStoreFile, '''
$_head
extension BatchStubs on Batch {
  void insert(Table table, Row row) {}
}
Future<void> f(Db db, Table table, List<Row> rows) async {
  await db.batch((batch) {
    rows.forEach((row) => batch.insert(table, row));
  });
}
''');
  }

  Future<void> test_allows_a_single_write_beside_a_mapping() async {
    await expectCleanIn(driftStoreFile, '''
$_head
Future<void> f(Db db, TableInfo<Table, Row> info, List<int> ids) async {
  await info.insertAll(ids.map((id) => Row()));
}
''');
  }

  Future<void> test_allows_a_write_in_a_non_iterable_callback() async {
    await expectCleanIn(driftStoreFile, '''
$_head
class Option {
  void map(void Function() action) {}
}
void f(Db db, Table table, Row row, Option option) {
  option.map(() => db.into(table).insert(row));
}
''');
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
