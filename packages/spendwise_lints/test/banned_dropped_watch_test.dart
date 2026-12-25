import 'package:spendwise_lints/src/rules/banned_dropped_watch.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/drift_rule_base.dart';

const _head = '''
class Db extends DatabaseConnectionUser {}
extension StreamStubs<T> on Stream<T> {
  Stream<R> map<R>(R Function(T event) convert) => throw 0;
}
''';

const _watchNames = ['watch', 'watchSingle', 'watchSingleOrNull'];

@reflectiveTest
class BannedDroppedWatchTest extends DriftRuleTest {
  @override
  BannedDroppedWatch createRule() => BannedDroppedWatch();

  Future<void> test_reports_a_dropped_subscription() async {
    await expectReportIn(driftStoreFile, '''
$_head
void f(Db db, Table table) {
  db.select(table).watch().listen((rows) {});
}
''', 'db.select(table).watch()');
  }

  Future<void> test_reports_a_dropped_transformed_subscription() async {
    await expectReportIn(driftStoreFile, '''
$_head
void f(Db db, Table table) {
  (db.select(table).watch()).map((rows) => rows.length).listen((count) {});
}
''', 'db.select(table).watch()');
  }

  Future<void> test_reports_every_dropped_watch() async {
    for (final name in _watchNames) {
      await expectReportIn(storeFileFor(name), '''
$_head
void f(Db db, Table table) {
  db.select(table).$name().listen((row) {});
}
''', 'db.select(table).$name()');
    }
  }

  Future<void> test_reports_a_dropped_stream() async {
    await expectReportIn(driftStoreFile, '''
$_head
void f(Db db, Table table) {
  db.select(table).watch();
}
''', 'db.select(table).watch()');
  }

  Future<void> test_allows_a_returned_stream() async {
    await expectCleanIn(driftStoreFile, '''
$_head
Stream<List<Row>> f(Db db, Table table) {
  return db.select(table).watch();
}
''');
  }

  Future<void> test_allows_an_arrow_returned_stream() async {
    await expectCleanIn(driftStoreFile, '''
$_head
Stream<List<Row>> f(Db db, Table table) => db.select(table).watch();
''');
  }

  Future<void> test_allows_a_stored_subscription() async {
    await expectCleanIn(driftStoreFile, '''
$_head
void f(Db db, Table table) {
  final subscription = db.select(table).watch().listen((rows) {});
  subscription.cancel();
}
''');
  }

  Future<void> test_allows_a_subscription_added_to_a_list() async {
    await expectCleanIn(driftStoreFile, '''
$_head
void f(Db db, Table table, List<Object> held) {
  held.add(db.select(table).watch().listen((rows) {}));
}
''');
  }

  Future<void> test_allows_an_awaited_first_event() async {
    await expectCleanIn(driftStoreFile, '''
$_head
Future<void> f(Db db, Table table) async {
  await db.select(table).watch().first;
}
''');
  }

  Future<void> test_allows_an_await_for_loop() async {
    await expectCleanIn(driftStoreFile, '''
$_head
Future<void> f(Db db, Table table) async {
  await for (final rows in db.select(table).watch()) {
    if (rows.isEmpty) return;
  }
}
''');
  }

  Future<void> test_allows_a_watch_on_a_non_drift_type() async {
    await expectCleanIn(driftStoreFile, '''
class Source {
  Stream<int> watch() => Stream.value(1);
}
void f(Source source, Table table) {
  source.watch().listen((value) {});
}
''');
  }

  Future<void> test_ignores_files_outside_the_checked_roots() async {
    await expectCleanIn(outsideFile, '''
$_head
void f(Db db, Table table) {
  db.select(table).watch().listen((rows) {});
}
''');
  }
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedDroppedWatchTest);
  });
}
