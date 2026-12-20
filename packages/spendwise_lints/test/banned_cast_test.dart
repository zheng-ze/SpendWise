import 'package:spendwise_lints/src/rules/banned_cast.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/type_rule_base.dart';

@reflectiveTest
class BannedCastTest extends TypeRuleTest {
  @override
  BannedCast createRule() => BannedCast();

  Future<void> test_reports_an_as_cast() async {
    await expectReportIn(uiFile, '''
int f(Object a) => a as int;
''', 'a as int');
  }

  Future<void> test_reports_an_as_cast_in_a_pattern() async {
    await expectReportIn(domainFile, '''
int f(Object a) {
  final (b as int) = a;
  return b;
}
''', 'b as int');
  }

  Future<void> test_allows_an_as_cast_in_the_mappers() async {
    await expectCleanIn(mappersFile, '''
int f(Object a) => a as int;
''');
  }

  Future<void> test_ignores_is_checks() async {
    await expectCleanIn(uiFile, '''
int f(Object a) => a is int ? a : 0;
''');
  }

  Future<void> test_ignores_test_files() async {
    await expectCleanIn(testFile, '''
int f(Object a) => a as int;
''');
  }

  Future<void> test_ignores_files_outside_lib_and_test() async {
    await expectCleanIn(outsideFile, '''
int f(Object a) => a as int;
''');
  }

  Future<void> test_ignores_generated_files() async {
    await expectCleanIn(generatedFile, '''
int f(Object a) => a as int;
''');
  }
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedCastTest);
  });
}
