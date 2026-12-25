import 'package:spendwise_lints/src/rules/banned_foreign_sort.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/type_rule_base.dart';

@reflectiveTest
class BannedForeignSortTest extends TypeRuleTest {
  @override
  BannedForeignSort createRule() => BannedForeignSort();

  Future<void> test_reports_sort_on_a_parameter() async {
    await expectReportIn(uiFile, '''
void f(List<int> a) {
  a.sort();
}
''', 'sort');
  }

  Future<void> test_reports_sort_on_a_field() async {
    await expectReportIn(domainFile, '''
class A {
  final List<int> a = [];
  void f() {
    a.sort();
  }
}
''', 'sort');
  }

  Future<void> test_reports_sort_on_a_field_of_a_parameter() async {
    await expectReportIn(domainFile, '''
class A {
  final List<int> items = [];
}
void f(A a) {
  a.items.sort();
}
''', 'sort');
  }

  Future<void> test_reports_sort_on_a_getter_result() async {
    await expectReportIn(uiFile, '''
class A {
  List<int> get a => [];
  void f() {
    a.sort();
  }
}
''', 'sort');
  }

  Future<void> test_reports_sort_on_a_local_aliasing_a_parameter() async {
    await expectReportIn(uiFile, '''
void f(List<int> a) {
  final b = a;
  b.sort();
}
''', 'sort');
  }

  Future<void> test_allows_sort_on_a_copy_in_a_cascade() async {
    await expectCleanIn(uiFile, '''
List<int> f(List<int> a) => a.toList()..sort();
''');
  }

  Future<void> test_allows_sort_on_a_list_literal_in_a_cascade() async {
    await expectCleanIn(uiFile, '''
List<int> f(List<int> a) => [...a]..sort();
''');
  }

  Future<void> test_allows_sort_on_a_local_copy() async {
    await expectCleanIn(uiFile, '''
List<int> f(List<int> a) {
  final copy = a.toList();
  copy.sort();
  return copy;
}
''');
  }

  Future<void> test_allows_sort_on_a_local_built_in_the_function() async {
    await expectCleanIn(domainFile, '''
List<int> f(Iterable<int> a) {
  final result = <int>[];
  for (final value in a) {
    result.add(value);
  }
  result.sort();
  return result;
}
''');
  }

  Future<void> test_allows_sort_on_a_local_created_by_list_of() async {
    await expectCleanIn(uiFile, '''
List<int> f(List<int> a) {
  final copy = List<int>.of(a);
  copy.sort();
  return copy;
}
''');
  }

  Future<void> test_ignores_sort_on_a_non_list() async {
    await expectCleanIn(uiFile, '''
class Bag {
  void sort() {}
}
void f(Bag a) {
  a.sort();
}
''');
  }

  Future<void> test_ignores_test_files() async {
    await expectCleanIn(testFile, '''
void f(List<int> a) {
  a.sort();
}
''');
  }

  Future<void> test_ignores_files_outside_lib_and_test() async {
    await expectCleanIn(outsideFile, '''
void f(List<int> a) {
  a.sort();
}
''');
  }

  Future<void> test_ignores_generated_files() async {
    await expectCleanIn(generatedFile, '''
void f(List<int> a) {
  a.sort();
}
''');
  }

  Future<void> test_allows_a_local_from_sublist() async {
    await expectCleanIn(uiFile, '''
extension on List<int> {
  List<int> sublist(int start) => [];
}
void f(List<int> a) { final b = a.sublist(0); b.sort(); }
''');
  }

  Future<void> test_allows_sort_on_an_owned_local_inside_a_closure() async {
    await expectCleanIn(uiFile, '''
void f() { final copy = <int>[]; void g() { copy.sort(); } g(); }
''');
  }

  Future<void> test_reports_sort_on_a_parameter_inside_a_closure() async {
    await expectReportIn(uiFile, '''
void f(List<int> a) { void g() { a.sort(); } g(); }
''', 'sort');
  }

  Future<void> test_allows_a_local_initialised_by_a_cascade() async {
    await expectCleanIn(uiFile, '''
void f(List<int> a) { final b = [...a]..add(1); b.sort(); }
''');
  }

  Future<void> test_allows_a_conditional_of_two_fresh_lists() async {
    await expectCleanIn(uiFile, '''
void f(List<int> a, bool x) { final b = x ? [...a] : a.toList(); b.sort(); }
''');
  }

  Future<void> test_reports_a_conditional_with_one_foreign_list() async {
    await expectReportIn(uiFile, '''
void f(List<int> a, bool x) { final b = x ? a : [1]; b.sort(); }
''', 'sort');
  }

  Future<void> test_reports_a_reassigned_local() async {
    await expectReportIn(uiFile, '''
void f(List<int> a) { var b = [1]; b = a; b.sort(); }
''', 'sort');
  }

  Future<void> test_reports_a_pattern_reassigned_local() async {
    await expectReportIn(uiFile, '''
void f(List<int> a) { var b = [1]; (b,) = (a,); b.sort(); }
''', 'sort');
  }

  Future<void> test_allows_a_var_that_is_never_reassigned() async {
    await expectCleanIn(uiFile, '''
void f() { var b = [1]; b.sort(); }
''');
  }

  Future<void> test_allows_a_local_from_a_dot_shorthand_constructor() async {
    await expectCleanIn(uiFile, '''
void f(List<int> a) { final List<int> b = .of(a); b.sort(); }
''');
  }
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedForeignSortTest);
  });
}
