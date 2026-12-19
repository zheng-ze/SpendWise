import 'package:spendwise_lints/src/rules/banned_enum_default_case.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/enum_rule_base.dart';

const _sealedShapes = '''
sealed class Shape {}
class Circle extends Shape {}
class Square extends Shape {}
''';

@reflectiveTest
class BannedEnumDefaultCaseTest extends EnumRuleTest {
  @override
  BannedEnumDefaultCase createRule() => BannedEnumDefaultCase();

  Future<void> test_reports_a_wildcard_in_an_enum_expression() async {
    const source =
        '''
$kindEnum
int f(Kind kind) => switch (kind) { Kind.a => 1, _ => 0 };
''';
    await expectReportIn(uiFile, source, '_ => 0');
  }

  Future<void> test_reports_a_wildcard_on_a_nullable_enum() async {
    const source =
        '''
$kindEnum
int f(Kind? kind) => switch (kind) { Kind.a => 1, _ => 0 };
''';
    await expectReportIn(domainFile, source, '_ => 0');
  }

  Future<void> test_reports_default_in_an_enum_statement() async {
    const source =
        '''
$kindEnum
int f(Kind kind) {
  switch (kind) {
    case Kind.a: return 1;
    default: return 0;
  }
}
''';
    await expectReportIn(uiFile, source, 'default: return 0;');
  }

  Future<void> test_reports_a_wildcard_case_in_an_enum_statement() async {
    const source =
        '''
$kindEnum
int f(Kind kind) {
  switch (kind) {
    case Kind.a: return 1;
    case _: return 0;
  }
}
''';
    await expectReportIn(uiFile, source, 'case _: return 0;');
  }

  Future<void> test_reports_a_wildcard_on_a_sealed_type() async {
    const source =
        '''
$_sealedShapes
int f(Shape shape) => switch (shape) { Circle() => 1, _ => 0 };
''';
    await expectReportIn(uiFile, source, '_ => 0');
  }

  Future<void> test_allows_every_case_listed() async {
    await expectCleanIn(uiFile, '''
$kindEnum
int f(Kind kind) => switch (kind) { Kind.a => 1, Kind.b => 2 };
''');
  }

  Future<void> test_allows_a_guarded_wildcard() async {
    await expectCleanIn(uiFile, '''
$kindEnum
int f(Kind kind, bool flag) =>
    switch (kind) { Kind.a => 1, _ when flag => 2, Kind.b => 3 };
''');
  }

  Future<void> test_allows_a_wildcard_on_an_int() async {
    await expectCleanIn(uiFile, '''
int f(int code) => switch (code) { 0 => 1, _ => 0 };
''');
  }

  Future<void> test_allows_default_on_a_string() async {
    await expectCleanIn(uiFile, '''
int f(String code) {
  switch (code) {
    case 'a': return 1;
    default: return 0;
  }
}
''');
  }

  Future<void> test_allows_a_wildcard_on_a_plain_class() async {
    await expectCleanIn(uiFile, '''
class Open { bool isOpen = true; }
int f(Open open) => switch (open) { Open(isOpen: true) => 1, _ => 0 };
''');
  }

  Future<void> test_reports_in_tests() async {
    const source =
        '''
$kindEnum
int f(Kind kind) => switch (kind) { Kind.a => 1, _ => 0 };
''';
    await expectReportIn(testFile, source, '_ => 0');
  }

  Future<void> test_ignores_generated_files() async {
    await expectCleanIn(generatedFile, '''
$kindEnum
int f(Kind kind) => switch (kind) { Kind.a => 1, _ => 0 };
''');
  }

  Future<void> test_ignores_files_outside_lib_and_test() async {
    await expectCleanIn(outsideFile, '''
$kindEnum
int f(Kind kind) => switch (kind) { Kind.a => 1, _ => 0 };
''');
  }
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedEnumDefaultCaseTest);
  });
}
