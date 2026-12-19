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
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedEnumToStringTest);
  });
}
