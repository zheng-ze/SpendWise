import 'package:spendwise_lints/src/rules/banned_non_final_late.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/type_rule_base.dart';

@reflectiveTest
class BannedNonFinalLateTest extends TypeRuleTest {
  @override
  BannedNonFinalLate createRule() => BannedNonFinalLate();

  Future<void> test_reports_a_late_field() async {
    await expectReportIn(uiFile, '''
class A {
  late int a;
}
''', 'late int a');
  }

  Future<void> test_reports_a_late_local() async {
    await expectReportIn(domainFile, '''
void f() {
  late int a;
  a = 1;
}
''', 'late int a');
  }

  Future<void> test_reports_a_late_top_level_variable() async {
    await expectReportIn(uiFile, '''
late int a;
''', 'late int a');
  }

  Future<void> test_allows_late_final() async {
    await expectCleanIn(uiFile, '''
class A {
  late final int a = 1;
}
''');
  }

  Future<void> test_ignores_a_plain_field() async {
    await expectCleanIn(uiFile, '''
class A {
  int a = 1;
}
''');
  }

  Future<void> test_ignores_test_files() async {
    await expectCleanIn(testFile, '''
late int a = 1;
''');
  }

  Future<void> test_ignores_files_outside_lib_and_test() async {
    await expectCleanIn(outsideFile, '''
late int a = 1;
''');
  }

  Future<void> test_ignores_generated_files() async {
    await expectCleanIn(generatedFile, '''
late int a = 1;
''');
  }
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedNonFinalLateTest);
  });
}
