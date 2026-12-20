import 'package:spendwise_lints/src/rules/banned_validation_assert.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/error_rule_base.dart';

@reflectiveTest
class BannedValidationAssertTest extends ErrorRuleTest {
  @override
  BannedValidationAssert createRule() => BannedValidationAssert();

  Future<void> test_reports_a_validation_assert_in_domain() async {
    const source = 'void f(int x) { assert(x > 0); }';
    await expectReportIn(domainFile, source, 'assert(x > 0);');
  }

  Future<void> test_reports_an_assert_with_a_message() async {
    const source = "void f(int x) { assert(x > 0, 'positive'); }";
    await expectReportIn(analysisFile, source, "assert(x > 0, 'positive');");
  }

  Future<void> test_reports_an_assert_initializer() async {
    const source = '''
class Box {
  Box(this.x) : assert(x > 0);

  final int x;
}
''';
    await expectReportIn(ocrFile, source, 'assert(x > 0)');
  }

  Future<void> test_reports_in_app_outside_ui() async {
    const source = 'void f(int x) { assert(x > 0); }';
    await expectReportIn(appFile, source, 'assert(x > 0);');
  }

  Future<void> test_reports_a_call_through_a_function_variable() async {
    const source = 'void f(bool Function() check) { assert(check()); }';
    await expectReportIn(domainFile, source, 'assert(check());');
  }

  Future<void> test_allows_a_debug_only_closure_block() async {
    await expectCleanIn(domainFile, '''
void f() {
  assert(() {
    return true;
  }());
}
''');
  }

  Future<void> test_allows_a_debug_assert_call() async {
    await expectCleanIn(appFile, '''
bool debugAssertReady() => true;

void f() {
  assert(debugAssertReady());
}
''');
  }

  Future<void> test_allows_an_assert_in_ui() async {
    await expectCleanIn(uiFile, 'void f(int x) { assert(x > 0); }');
  }

  Future<void> test_allows_an_assert_in_tests() async {
    await expectCleanIn(testFile, 'void f(int x) { assert(x > 0); }');
  }

  Future<void> test_ignores_generated_files() async {
    await expectCleanIn(generatedFile, 'void f(int x) { assert(x > 0); }');
  }
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedValidationAssertTest);
  });
}
