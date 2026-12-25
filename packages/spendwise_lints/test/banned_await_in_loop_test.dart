import 'package:spendwise_lints/src/rules/banned_await_in_loop.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/type_rule_base.dart';

const _stubs = '''
Future<int> load(int id) async => id;
Future<void> save(int id) async {}
class Db {
  Future<T> transaction<T>(Future<T> Function() action) => action();
}
''';

@reflectiveTest
class BannedAwaitInLoopTest extends TypeRuleTest {
  @override
  BannedAwaitInLoop createRule() => BannedAwaitInLoop();

  Future<void> test_reports_an_await_of_the_loop_variable() async {
    await expectReportIn(domainFile, '''
$_stubs
Future<void> f(List<int> ids) async {
  for (final id in ids) {
    await save(id);
  }
}
''', 'await save(id)');
  }

  Future<void> test_reports_an_await_through_a_body_local() async {
    await expectReportIn(domainFile, '''
$_stubs
Future<void> f(List<int> ids) async {
  for (final id in ids) {
    final next = id + 1;
    await save(next);
  }
}
''', 'await save(next)');
  }

  Future<void> test_reports_an_await_in_a_collection_for() async {
    await expectReportIn(domainFile, '''
$_stubs
Future<List<int>> f(List<int> ids) async {
  return [for (final id in ids) await load(id)];
}
''', 'await load(id)');
  }

  Future<void> test_reports_a_loop_without_braces() async {
    await expectReportIn(domainFile, '''
$_stubs
Future<void> f(List<int> ids) async {
  for (final id in ids) await save(id);
}
''', 'await save(id)');
  }

  Future<void> test_allows_an_await_inside_a_transaction() async {
    await expectCleanIn(domainFile, '''
$_stubs
Future<void> f(Db db, List<int> ids) async {
  await db.transaction(() async {
    for (final id in ids) {
      await save(id);
    }
  });
}
''');
  }

  Future<void> test_allows_an_index_loop() async {
    await expectCleanIn(domainFile, '''
$_stubs
Future<void> f() async {
  for (var i = 0; i < 3; i++) {
    await save(i);
  }
}
''');
  }

  Future<void> test_allows_a_while_loop() async {
    await expectCleanIn(domainFile, '''
$_stubs
Future<void> f(List<int> ids) async {
  while (ids.isNotEmpty) {
    await save(ids.removeLast());
  }
}
''');
  }

  Future<void> test_allows_an_await_for_over_a_stream() async {
    await expectCleanIn(domainFile, '''
$_stubs
Future<void> f(Stream<int> ids) async {
  await for (final id in ids) {
    await save(id);
  }
}
''');
  }

  Future<void> test_allows_a_used_result() async {
    await expectCleanIn(domainFile, '''
$_stubs
Future<int> f(List<int> ids) async {
  var total = 0;
  for (final id in ids) {
    total += await load(id);
  }
  return total;
}
''');
  }

  Future<void> test_allows_a_loop_that_returns_early() async {
    await expectCleanIn(domainFile, '''
$_stubs
Future<void> f(List<int> ids) async {
  for (final id in ids) {
    await save(id);
    if (id == 0) return;
  }
}
''');
  }

  Future<void> test_allows_an_await_that_ignores_the_loop_variable() async {
    await expectCleanIn(domainFile, '''
$_stubs
Future<void> f(List<int> ids) async {
  for (final id in ids) {
    await save(1);
  }
}
''');
  }

  Future<void> test_allows_two_awaits_in_one_body() async {
    await expectCleanIn(domainFile, '''
$_stubs
Future<void> f(List<int> ids) async {
  for (final id in ids) {
    await save(id);
    await save(id + 1);
  }
}
''');
  }

  Future<void> test_allows_a_nested_await() async {
    await expectCleanIn(domainFile, '''
$_stubs
Future<void> f(List<int> ids) async {
  for (final id in ids) {
    await save(await load(id));
  }
}
''');
  }

  Future<void> test_allows_a_counter_in_the_body() async {
    await expectCleanIn(domainFile, '''
$_stubs
Future<void> f(List<int> ids) async {
  var done = 0;
  for (final id in ids) {
    done++;
    await save(id);
  }
}
''');
  }

  Future<void> test_allows_a_prefix_decrement_in_the_body() async {
    await expectCleanIn(domainFile, '''
$_stubs
Future<void> f(List<int> ids) async {
  var left = 3;
  for (final id in ids) {
    final next = --left;
    await save(next + id);
  }
}
''');
  }

  Future<void> test_allows_a_collection_for_with_a_used_nothing() async {
    await expectCleanIn(domainFile, '''
$_stubs
Future<List<int>> f(List<int> ids) async {
  return [for (final id in ids) await load(1)];
}
''');
  }

  Future<void>
  test_allows_an_await_inside_a_transaction_in_a_collection() async {
    await expectCleanIn(domainFile, '''
$_stubs
Future<List<int>> f(Db db, List<int> ids) {
  return db.transaction(() async {
    return [for (final id in ids) await load(id)];
  });
}
''');
  }

  Future<void> test_allows_an_assignment_inside_the_awaited_call() async {
    await expectCleanIn(domainFile, '''
$_stubs
Future<void> f(List<int> ids) async {
  var last = 0;
  for (final id in ids) {
    await save(last = id);
  }
}
''');
  }

  Future<void> test_allows_a_postfix_increment_inside_the_awaited_call() async {
    await expectCleanIn(domainFile, '''
$_stubs
Future<void> f(List<int> ids) async {
  var count = 0;
  for (final id in ids) {
    await save(id + count++);
  }
}
''');
  }

  Future<void> test_allows_a_prefix_increment_inside_the_awaited_call() async {
    await expectCleanIn(domainFile, '''
$_stubs
Future<void> f(List<int> ids) async {
  var count = 0;
  for (final id in ids) {
    await save(id + ++count);
  }
}
''');
  }

  Future<void> test_allows_a_throw_inside_the_awaited_call() async {
    await expectCleanIn(domainFile, '''
$_stubs
Future<void> f(List<int> ids) async {
  for (final id in ids) {
    await save(id > 0 ? id : throw 'negative');
  }
}
''');
  }

  Future<void> test_allows_an_await_in_a_local_declaration() async {
    await expectCleanIn(domainFile, '''
$_stubs
Future<void> f(List<int> ids) async {
  for (final id in ids) {
    final loaded = await load(id);
    await save(loaded);
  }
}
''');
  }

  Future<void> test_allows_a_nested_await_in_a_collection_for() async {
    await expectCleanIn(domainFile, '''
$_stubs
Future<List<int>> f(List<int> ids) async {
  return [for (final id in ids) await load(await load(id))];
}
''');
  }

  Future<void> test_allows_an_assignment_in_a_collection_for() async {
    await expectCleanIn(domainFile, '''
$_stubs
Future<List<int>> f(List<int> ids) async {
  var last = 0;
  return [for (final id in ids) await load(last = id)];
}
''');
  }

  Future<void> test_allows_an_assignment_in_a_local_declaration() async {
    await expectCleanIn(domainFile, '''
$_stubs
Future<void> f(List<int> ids) async {
  var last = 0;
  for (final id in ids) {
    final next = last = id;
    await save(next);
  }
}
''');
  }

  Future<void> test_allows_a_synchronous_loop() async {
    await expectCleanIn(domainFile, '''
$_stubs
void f(List<int> ids) {
  for (final id in ids) {
    print(id);
  }
}
''');
  }

  Future<void> test_ignores_test_files() async {
    await expectCleanIn(testFile, '''
$_stubs
Future<void> f(List<int> ids) async {
  for (final id in ids) {
    await save(id);
  }
}
''');
  }

  Future<void> test_reports_an_await_collected_into_a_list() async {
    await expectReportIn(domainFile, '''
$_stubs
Future<void> f(List<int> ids, List<int> r) async {
  for (final id in ids) {
    r.add(await load(id));
  }
}
''', 'await load(id)');
  }

  Future<void> test_allows_a_collected_await_that_reads_the_results() async {
    await expectCleanIn(domainFile, '''
$_stubs
Future<void> f(List<int> ids, List<int> r) async {
  for (final id in ids) {
    r.add(await load(id + r.length));
  }
}
''');
  }

  Future<void> test_allows_an_add_to_a_non_collection() async {
    await expectCleanIn(domainFile, '''
$_stubs
class Sink { void add(int v) {} }
Future<void> f(List<int> ids, Sink r) async {
  for (final id in ids) {
    r.add(await load(id));
  }
}
''');
  }
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedAwaitInLoopTest);
  });
}
