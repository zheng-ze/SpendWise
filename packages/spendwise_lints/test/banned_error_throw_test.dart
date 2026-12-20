import 'package:spendwise_lints/src/rules/banned_error_throw.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/error_rule_base.dart';

@reflectiveTest
class BannedErrorThrowTest extends ErrorRuleTest {
  @override
  BannedErrorThrow createRule() => BannedErrorThrow();

  Future<void> test_reports_state_error_in_domain() async {
    const source = "void f() => throw StateError('bad');";
    await expectReportIn(domainFile, source, "throw StateError('bad')");
  }

  Future<void> test_reports_argument_error_in_analysis() async {
    const source = "void f() { throw ArgumentError('bad'); }";
    await expectReportIn(analysisFile, source, "throw ArgumentError('bad')");
  }

  Future<void> test_reports_argument_error_value_in_ocr() async {
    const source = "void f() { throw ArgumentError.value(1, 'x', 'bad'); }";
    await expectReportIn(
      ocrFile,
      source,
      "throw ArgumentError.value(1, 'x', 'bad')",
    );
  }

  Future<void> test_reports_in_app_outside_ui() async {
    const source = "void f() => throw UnsupportedError('bad');";
    await expectReportIn(appFile, source, "throw UnsupportedError('bad')");
  }

  Future<void> test_reports_a_custom_error_subclass() async {
    const source = '''
class Broken extends Error {}

void f() => throw Broken();
''';
    await expectReportIn(domainFile, source, 'throw Broken()');
  }

  Future<void> test_reports_in_a_switch_expression() async {
    const source = '''
int f(int code) => switch (code) {
  0 => 0,
  _ => throw ArgumentError.value(code, 'code', 'Unknown'),
};
''';
    await expectReportIn(
      domainFile,
      source,
      "throw ArgumentError.value(code, 'code', 'Unknown')",
    );
  }

  Future<void> test_allows_a_typed_exception() async {
    await expectCleanIn(domainFile, '''
class Failure implements Exception {}

void f() => throw Failure();
''');
  }

  Future<void> test_allows_a_format_exception() async {
    await expectCleanIn(domainFile, "void f() => throw FormatException('x');");
  }

  Future<void> test_allows_rethrow() async {
    await expectCleanIn(domainFile, '''
void f() {
  try {
    g();
  } on FormatException {
    rethrow;
  }
}

void g() {}
''');
  }

  Future<void> test_allows_an_error_in_ui() async {
    await expectCleanIn(uiFile, "void f() => throw StateError('bad');");
  }

  Future<void> test_allows_an_error_in_tests() async {
    await expectCleanIn(testFile, "void f() => throw StateError('bad');");
  }

  Future<void> test_allows_an_error_in_test_support() async {
    await expectCleanIn(
      testSupportFile,
      "void f() => throw StateError('bad');",
    );
  }

  Future<void> test_ignores_generated_files() async {
    await expectCleanIn(generatedFile, "void f() => throw StateError('bad');");
  }
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedErrorThrowTest);
  });
}
