import 'package:spendwise_lints/src/rules/banned_enum_to_string.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/enum_rule_base.dart';

@reflectiveTest
class BannedEnumToStringTest extends EnumRuleTest {
  @override
  BannedEnumToString createRule() => BannedEnumToString();

  Future<void> test_reports_to_string() async {
    const source =
        '''
$kindEnum
String f(Kind kind) => kind.toString();
''';
    await expectReportIn(mappersFile, source, 'kind.toString()');
  }

  Future<void> test_reports_interpolation() async {
    const source = r'''
enum Kind { a, b }
String f(Kind kind) => 'kind $kind';
''';
    await expectReportIn(settingsFile, source, r'$kind');
  }

  Future<void> test_allows_other_types() async {
    await expectCleanIn(domainFile, r'''
String f(int i, String s) => '$i ${s.toString()} ${i.toString()}';
''');
  }

  Future<void> test_reports_to_string_in_ui_code() async {
    const source =
        '''
$kindEnum
String f(Kind kind) => kind.toString();
''';
    await expectReportIn(uiFile, source, 'kind.toString()');
  }

  Future<void> test_allows_other_methods_on_an_enum() async {
    await expectCleanIn(domainFile, '''
$kindEnum
extension on Kind {
  int compareTo(Kind other) => 0;
}
int f(Kind kind) => kind.compareTo(Kind.b) + kind.hashCode;
String g(Kind kind) => kind.hashCode.toString();
''');
  }

  Future<void> test_ignores_generated_files() async {
    await expectCleanIn(generatedFile, '''
$kindEnum
String f(Kind kind) => kind.toString();
''');
  }

  Future<void> test_ignores_files_outside_lib_and_test() async {
    await expectCleanIn(outsideFile, '''
$kindEnum
String f(Kind kind) => kind.toString();
''');
  }
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedEnumToStringTest);
  });
}
