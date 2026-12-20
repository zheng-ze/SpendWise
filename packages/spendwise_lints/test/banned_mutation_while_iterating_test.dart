import 'package:spendwise_lints/src/rules/banned_mutation_while_iterating.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/type_rule_base.dart';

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
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedMutationWhileIteratingTest);
  });
}
