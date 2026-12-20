import 'package:spendwise_lints/src/rules/banned_null_assertion.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/type_rule_base.dart';

@reflectiveTest
class BannedNullAssertionTest extends TypeRuleTest {
  @override
  BannedNullAssertion createRule() => BannedNullAssertion();

  Future<void> test_reports_a_postfix_bang() async {
    await expectReportIn(uiFile, '''
int f(int? a) => a!;
''', 'a!');
  }

  Future<void> test_reports_a_bang_on_a_map_lookup() async {
    await expectReportIn(domainFile, '''
int f(Map<String, int> a) => a['k']!;
''', "a['k']!");
  }

  Future<void> test_reports_a_null_assert_pattern() async {
    await expectReportIn(uiFile, '''
int f(int? a) {
  switch (a) {
    case var b!:
      return b;
  }
}
''', 'var b!');
  }

  Future<void> test_reports_a_bang_even_after_a_guard() async {
    await expectReportIn(uiFile, '''
int f(Map<String, int> a) {
  if (!a.containsKey('k')) return 0;
  return a['k']!;
}
''', "a['k']!");
  }

  Future<void> test_ignores_not_equals() async {
    await expectCleanIn(uiFile, '''
bool f(int a, int b) => a != b;
''');
  }

  Future<void> test_ignores_a_negated_boolean() async {
    await expectCleanIn(uiFile, '''
bool f(bool a) => !a;
''');
  }

  Future<void> test_ignores_test_files() async {
    await expectCleanIn(testFile, '''
int f(int? a) => a!;
''');
  }

  Future<void> test_ignores_files_outside_lib_and_test() async {
    await expectCleanIn(outsideFile, '''
int f(int? a) => a!;
''');
  }

  Future<void> test_ignores_generated_files() async {
    await expectCleanIn(generatedFile, '''
int f(int? a) => a!;
''');
  }
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedNullAssertionTest);
  });
}
