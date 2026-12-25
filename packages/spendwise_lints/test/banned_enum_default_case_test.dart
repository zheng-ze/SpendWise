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

  Future<void> test_reports_a_variable_catch_all() async {
    await expectReportIn(uiFile, '''
sealed class R {}
class A extends R {}
class B extends R {}
int f(R r) => switch (r) { A() => 1, final other => other.hashCode };
''', 'final other => other.hashCode');
  }

  Future<void> test_reports_a_typed_variable_catch_all_case() async {
    await expectReportIn(uiFile, '''
sealed class R {}
class A extends R {}
class B extends R {}
int f(R r) { switch (r) { case A(): return 1; case final R other: return other.hashCode; } }
''', 'case final R other: return other.hashCode;');
  }

  Future<void> test_reports_an_object_catch_all() async {
    await expectReportIn(uiFile, '''
sealed class R {}
class A extends R {}
class B extends R {}
int f(R r) => switch (r) { A() => 1, Object() => 2 };
''', 'Object() => 2');
  }

  Future<void> test_reports_a_scrutinee_type_catch_all() async {
    await expectReportIn(uiFile, '''
sealed class R {}
class A extends R {}
class B extends R {}
int f(R r) => switch (r) { A() => 1, R() => 2 };
''', 'R() => 2');
  }

  Future<void> test_reports_a_catch_all_on_a_nullable_scrutinee() async {
    await expectReportIn(uiFile, '''
sealed class R {}
class A extends R {}
class B extends R {}
int f(R? r) => switch (r) { A() => 1, final R other => 2, null => 3 };
''', 'final R other => 2');
  }

  Future<void> test_allows_typed_wildcards_covering_each_subtype() async {
    await expectCleanIn(uiFile, '''
sealed class R {}
class A extends R {}
class B extends R {}
int f(R r) => switch (r) { A _ => 1, B _ => 2 };
''');
  }

  Future<void> test_allows_typed_variables_covering_each_subtype() async {
    await expectCleanIn(uiFile, '''
sealed class R {}
class A extends R {}
class B extends R {}
int f(R r) => switch (r) { final A a => 1, final B b => 2 };
''');
  }

  Future<void> test_allows_a_guarded_variable() async {
    await expectCleanIn(uiFile, '''
sealed class R {}
class A extends R {}
class B extends R {}
int f(R r, bool x) => switch (r) { final other when x => 1, A() => 2, B() => 3 };
''');
  }
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedEnumDefaultCaseTest);
  });
}
