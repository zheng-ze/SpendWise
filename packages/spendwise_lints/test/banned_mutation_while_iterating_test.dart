import 'package:spendwise_lints/src/rules/banned_mutation_while_iterating.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/type_rule_base.dart';

const _missingMembers = '''
extension MissingList<T> on List<T> {
  void insert(int index, T value) {}
  void insertAll(int index, Iterable<T> values) {}
  void removeRange(int start, int end) {}
  void removeWhere(bool Function(T) test) {}
  void retainWhere(bool Function(T) test) {}
}
extension MissingIterable<T> on Iterable<T> {
  Iterable<T> skip(int count) => this;
  Iterable<T> skipWhile(bool Function(T) test) => this;
  Iterable<T> take(int count) => this;
  Iterable<T> takeWhile(bool Function(T) test) => this;
  Iterable<T> followedBy(Iterable<T> other) => this;
  Iterable<T> get reversed => this;
}
extension MissingMap<K, V> on Map<K, V> {
  void addEntries(Iterable<Object> entries) {}
  void clear() {}
}''';

@reflectiveTest
class BannedMutationWhileIteratingTest extends TypeRuleTest {
  @override
  BannedMutationWhileIterating createRule() => BannedMutationWhileIterating();

  Future<void> test_reports_add_while_iterating_a_list() async {
    await expectReportIn(uiFile, '''
void f(List<int> a) {
  for (final x in a) {
    a.add(x);
  }
}
''', 'a.add(x)');
  }

  Future<void> test_reports_remove_while_iterating_a_set() async {
    await expectReportIn(domainFile, '''
void f(Set<int> a) {
  for (final x in a) {
    a.remove(x);
  }
}
''', 'a.remove(x)');
  }

  Future<void> test_reports_a_mutation_inside_a_nested_block() async {
    await expectReportIn(uiFile, '''
void f(List<int> a) {
  for (final x in a) {
    if (x > 0) {
      a.removeAt(0);
    }
  }
}
''', 'a.removeAt(0)');
  }

  Future<void> test_reports_a_map_mutation_while_iterating_its_keys() async {
    await expectReportIn(uiFile, '''
void f(Map<int, int> a) {
  for (final k in a.keys) {
    a.remove(k);
  }
}
''', 'a.remove(k)');
  }

  Future<void> test_reports_a_field_mutation_through_this() async {
    await expectReportIn(uiFile, '''
class A {
  final List<int> a = [];
  void f() {
    for (final x in this.a) {
      a.add(x);
    }
  }
}
''', 'a.add(x)');
  }

  Future<void> test_reports_a_mutation_inside_for_each() async {
    await expectReportIn(uiFile, '''
void f(List<int> a) {
  a.forEach((x) {
    a.add(x);
  });
}
''', 'a.add(x)');
  }

  Future<void> test_allows_iterating_a_copy() async {
    await expectCleanIn(uiFile, '''
void f(List<int> a) {
  for (final x in a.toList()) {
    a.add(x);
  }
}
''');
  }

  Future<void> test_allows_mutating_another_collection() async {
    await expectCleanIn(uiFile, '''
void f(List<int> a, List<int> b) {
  for (final x in a) {
    b.add(x);
  }
}
''');
  }

  Future<void> test_ignores_test_files() async {
    await expectCleanIn(testFile, '''
void f(List<int> a) {
  for (final x in a) {
    a.add(x);
  }
}
''');
  }

  Future<void> test_ignores_files_outside_lib_and_test() async {
    await expectCleanIn(outsideFile, '''
void f(List<int> a) {
  for (final x in a) {
    a.add(x);
  }
}
''');
  }

  Future<void> test_ignores_generated_files() async {
    await expectCleanIn(generatedFile, '''
void f(List<int> a) {
  for (final x in a) {
    a.add(x);
  }
}
''');
  }

  Future<void> test_reports_the_mutator_add() async {
    await expectReportIn(uiFile, '''
void f(List<int> a) { for (final x in a) { a.add(x); } }
''', 'a.add(x)');
  }

  Future<void> test_reports_the_mutator_addAll() async {
    await expectReportIn(uiFile, '''
void f(List<int> a) { for (final x in a) { a.addAll([x]); } }
''', 'a.addAll([x])');
  }

  Future<void> test_reports_the_mutator_addEntries() async {
    await expectReportIn(uiFile, '''
$_missingMembers
void f(Map<int, int> a) { for (final x in a.keys) { a.addEntries([]); } }
''', 'a.addEntries([])');
  }

  Future<void> test_reports_the_mutator_clear() async {
    await expectReportIn(uiFile, '''
void f(List<int> a) { for (final x in a) { a.clear(); } }
''', 'a.clear()');
  }

  Future<void> test_reports_the_mutator_insert() async {
    await expectReportIn(uiFile, '''
$_missingMembers
void f(List<int> a) { for (final x in a) { a.insert(0, x); } }
''', 'a.insert(0, x)');
  }

  Future<void> test_reports_the_mutator_insertAll() async {
    await expectReportIn(uiFile, '''
$_missingMembers
void f(List<int> a) { for (final x in a) { a.insertAll(0, [x]); } }
''', 'a.insertAll(0, [x])');
  }

  Future<void> test_reports_the_mutator_putIfAbsent() async {
    await expectReportIn(uiFile, '''
void f(Map<int, int> a) { for (final x in a.keys) { a.putIfAbsent(x, () => x); } }
''', 'a.putIfAbsent(x, () => x)');
  }

  Future<void> test_reports_the_mutator_remove() async {
    await expectReportIn(uiFile, '''
void f(List<int> a) { for (final x in a) { a.remove(x); } }
''', 'a.remove(x)');
  }

  Future<void> test_reports_the_mutator_removeAt() async {
    await expectReportIn(uiFile, '''
void f(List<int> a) { for (final x in a) { a.removeAt(0); } }
''', 'a.removeAt(0)');
  }

  Future<void> test_reports_the_mutator_removeLast() async {
    await expectReportIn(uiFile, '''
void f(List<int> a) { for (final x in a) { a.removeLast(); } }
''', 'a.removeLast()');
  }

  Future<void> test_reports_the_mutator_removeRange() async {
    await expectReportIn(uiFile, '''
$_missingMembers
void f(List<int> a) { for (final x in a) { a.removeRange(0, 1); } }
''', 'a.removeRange(0, 1)');
  }

  Future<void> test_reports_the_mutator_removeWhere() async {
    await expectReportIn(uiFile, '''
$_missingMembers
void f(List<int> a) { for (final x in a) { a.removeWhere((e) => true); } }
''', 'a.removeWhere((e) => true)');
  }

  Future<void> test_reports_the_mutator_retainWhere() async {
    await expectReportIn(uiFile, '''
$_missingMembers
void f(List<int> a) { for (final x in a) { a.retainWhere((e) => true); } }
''', 'a.retainWhere((e) => true)');
  }

  Future<void> test_reports_a_mutation_under_where() async {
    await expectReportIn(uiFile, '''
void f(List<int> a) { for (final x in a.where((e) => true)) { a.remove(x); } }
''', 'a.remove(x)');
  }

  Future<void> test_reports_a_mutation_under_map() async {
    await expectReportIn(uiFile, '''
void f(List<int> a) { for (final x in a.map((e) => e)) { a.remove(x); } }
''', 'a.remove(x)');
  }

  Future<void> test_reports_a_mutation_under_skip() async {
    await expectReportIn(uiFile, '''
$_missingMembers
void f(List<int> a) { for (final x in a.skip(1)) { a.remove(x); } }
''', 'a.remove(x)');
  }

  Future<void> test_reports_a_mutation_under_skipWhile() async {
    await expectReportIn(uiFile, '''
$_missingMembers
void f(List<int> a) { for (final x in a.skipWhile((e) => true)) { a.remove(x); } }
''', 'a.remove(x)');
  }

  Future<void> test_reports_a_mutation_under_take() async {
    await expectReportIn(uiFile, '''
$_missingMembers
void f(List<int> a) { for (final x in a.take(1)) { a.remove(x); } }
''', 'a.remove(x)');
  }

  Future<void> test_reports_a_mutation_under_takeWhile() async {
    await expectReportIn(uiFile, '''
$_missingMembers
void f(List<int> a) { for (final x in a.takeWhile((e) => true)) { a.remove(x); } }
''', 'a.remove(x)');
  }

  Future<void> test_reports_a_mutation_under_whereType() async {
    await expectReportIn(uiFile, '''
void f(List<int> a) { for (final x in a.whereType<int>()) { a.remove(x); } }
''', 'a.remove(x)');
  }

  Future<void> test_reports_a_mutation_under_expand() async {
    await expectReportIn(uiFile, '''
void f(List<int> a) { for (final x in a.expand((e) => [e])) { a.remove(x); } }
''', 'a.remove(x)');
  }

  Future<void> test_reports_a_mutation_under_followedBy() async {
    await expectReportIn(uiFile, '''
$_missingMembers
void f(List<int> a) { for (final x in a.followedBy([1])) { a.remove(x); } }
''', 'a.remove(x)');
  }

  Future<void> test_reports_a_mutation_under_reversed() async {
    await expectReportIn(uiFile, '''
$_missingMembers
void f(List<int> a) { for (final x in a.reversed) { a.remove(x); } }
''', 'a.remove(x)');
  }

  Future<void> test_reports_a_mutation_under_keys() async {
    await expectReportIn(uiFile, '''
$_missingMembers
void f(Map<int, int> a) { for (final x in a.keys) { a.clear(); } }
''', 'a.clear()');
  }

  Future<void> test_reports_a_mutation_under_values() async {
    await expectReportIn(uiFile, '''
$_missingMembers
void f(Map<int, int> a) { for (final x in a.values) { a.clear(); } }
''', 'a.clear()');
  }

  Future<void> test_reports_a_mutation_under_entries() async {
    await expectReportIn(uiFile, '''
$_missingMembers
void f(Map<int, int> a) { for (final x in a.entries) { a.clear(); } }
''', 'a.clear()');
  }

  Future<void> test_reports_a_new_key_written_while_iterating_keys() async {
    await expectReportIn(uiFile, '''
void f(Map<int, int> a) { for (final k in a.keys) { a[k + 1] = 1; } }
''', 'a[k + 1] = 1');
  }

  Future<void> test_reports_a_new_key_written_inside_for_each() async {
    await expectReportIn(uiFile, '''
void f(Map<int, int> a) { a.forEach((k, v) { a[k + 1] = v; }); }
''', 'a[k + 1] = v');
  }

  Future<void> test_allows_writing_the_current_key() async {
    await expectCleanIn(uiFile, '''
void f(Map<int, int> a) { for (final k in a.keys) { a[k] = 1; } a.forEach((k, v) { a[k] = v + 1; }); }
''');
  }

  Future<void> test_allows_writing_the_current_entry_key() async {
    await expectCleanIn(uiFile, '''
void f(Map<int, int> a) { for (final e in a.entries) { a[e.key] = e.value + 1; } }
''');
  }

  Future<void> test_allows_an_index_write_on_a_list() async {
    await expectCleanIn(uiFile, '''
void f(List<int> a) { for (final x in a) { a[0] = x; } }
''');
  }

  Future<void> test_allows_a_chain_ending_in_toList() async {
    await expectCleanIn(uiFile, '''
void f(List<int> a) { for (final x in a.where((e) => true).toList()) { a.remove(x); } }
''');
  }

  Future<void> test_allows_a_chain_ending_in_toSet() async {
    await expectCleanIn(uiFile, '''
void f(List<int> a) { for (final x in a.where((e) => true).toSet()) { a.remove(x); } }
''');
  }

  Future<void> test_allows_a_mutation_before_return() async {
    await expectCleanIn(uiFile, '''
void f(List<int> a) { for (final x in a) { if (x > 0) { a.remove(x); return; } } }
''');
  }

  Future<void> test_allows_a_mutation_before_break() async {
    await expectCleanIn(uiFile, '''
void f(List<int> a) { for (final x in a) { if (x > 0) { a.remove(x); break; } } }
''');
  }

  Future<void> test_allows_a_mutation_inside_a_return() async {
    await expectCleanIn(uiFile, '''
bool f(List<int> a) { for (final x in a) { return a.remove(x); } return false; }
''');
  }

  Future<void> test_reports_a_break_that_leaves_an_inner_loop_only() async {
    await expectReportIn(uiFile, '''
void f(List<int> a) { for (final x in a) { while (x > 0) { a.remove(x); break; } } }
''', 'a.remove(x)');
  }

  Future<void> test_reports_a_return_inside_for_each() async {
    await expectReportIn(uiFile, '''
void f(List<int> a) { a.forEach((x) { a.remove(x); return; }); }
''', 'a.remove(x)');
  }

  Future<void> test_reports_a_new_key_under_where_on_keys() async {
    await expectReportIn(uiFile, '''
$_missingMembers
void f(Map<int, int> a) {
  for (final k in a.keys.where((e) => true)) {
    a[k + 1] = 1;
  }
}
''', 'a[k + 1] = 1');
  }

  Future<void> test_reports_a_new_key_under_skip_on_keys() async {
    await expectReportIn(uiFile, '''
$_missingMembers
void f(Map<int, int> a) {
  for (final k in a.keys.skip(1)) {
    a[k + 1] = 1;
  }
}
''', 'a[k + 1] = 1');
  }

  Future<void> test_reports_a_new_key_under_skipWhile_on_keys() async {
    await expectReportIn(uiFile, '''
$_missingMembers
void f(Map<int, int> a) {
  for (final k in a.keys.skipWhile((e) => true)) {
    a[k + 1] = 1;
  }
}
''', 'a[k + 1] = 1');
  }

  Future<void> test_reports_a_new_key_under_take_on_keys() async {
    await expectReportIn(uiFile, '''
$_missingMembers
void f(Map<int, int> a) {
  for (final k in a.keys.take(1)) {
    a[k + 1] = 1;
  }
}
''', 'a[k + 1] = 1');
  }

  Future<void> test_reports_a_new_key_under_takeWhile_on_keys() async {
    await expectReportIn(uiFile, '''
$_missingMembers
void f(Map<int, int> a) {
  for (final k in a.keys.takeWhile((e) => true)) {
    a[k + 1] = 1;
  }
}
''', 'a[k + 1] = 1');
  }

  Future<void> test_allows_a_write_keyed_by_a_mapped_element() async {
    await expectCleanIn(uiFile, '''
void f(Map<int, int> a) {
  for (final k in a.keys.map((e) => e)) {
    a[k] = 1;
  }
}
''');
  }
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedMutationWhileIteratingTest);
  });
}
