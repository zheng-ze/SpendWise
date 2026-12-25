import 'package:spendwise_lints/src/rules/banned_nullable_text.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/type_rule_base.dart';

@reflectiveTest
class BannedNullableTextTest extends TypeRuleTest {
  @override
  BannedNullableText createRule() => BannedNullableText();

  Future<void> test_reports_interpolating_a_nullable() async {
    await expectReportIn(uiFile, r'''
String f(String? s) => 'name $s';
''', r'$s');
  }

  Future<void> test_reports_interpolating_a_nullable_expression() async {
    await expectReportIn(uiFile, r'''
String f(int? n) => 'count ${n}';
''', r'${n}');
  }

  Future<void> test_reports_to_string_on_a_nullable() async {
    await expectReportIn(domainFile, '''
String f(int? n) => n.toString();
''', 'n.toString()');
  }

  Future<void> test_allows_interpolating_a_non_nullable() async {
    await expectCleanIn(uiFile, r'''
String f(String s, int n) => '$s $n';
''');
  }

  Future<void> test_allows_a_promoted_nullable() async {
    await expectCleanIn(uiFile, r'''
String f(String? s) => s == null ? 'none' : 'name $s';
''');
  }

  Future<void> test_allows_to_string_on_a_non_nullable() async {
    await expectCleanIn(uiFile, '''
String f(int n) => n.toString();
''');
  }

  Future<void> test_allows_other_methods_on_a_nullable() async {
    await expectCleanIn(uiFile, '''
int? f(String? s) => s?.length;
''');
  }

  Future<void> test_ignores_test_files() async {
    await expectCleanIn(testFile, r'''
String f(String? s) => 'name $s';
''');
  }

  Future<void> test_ignores_files_outside_lib_and_test() async {
    await expectCleanIn(outsideFile, r'''
String f(String? s) => 'name $s';
''');
  }

  Future<void> test_ignores_generated_files() async {
    await expectCleanIn(generatedFile, r'''
String f(String? s) => 'name $s';
''');
  }

  Future<void> test_allows_a_null_aware_to_string_with_a_fallback() async {
    await expectCleanIn(domainFile, '''
String f(int? v) => v?.toString() ?? '';
''');
  }

  Future<void> test_allows_a_null_aware_to_string() async {
    await expectCleanIn(domainFile, '''
String? f(int? v) => v?.toString();
''');
  }
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedNullableTextTest);
  });
}
