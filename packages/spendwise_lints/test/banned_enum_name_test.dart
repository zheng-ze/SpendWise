import 'package:spendwise_lints/src/rules/banned_enum_name.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/enum_rule_base.dart';

@reflectiveTest
class BannedEnumNameTest extends EnumRuleTest {
  @override
  BannedEnumName createRule() => BannedEnumName();

  Future<void> test_reports_name_in_persistence() async {
    const source =
        '''
$kindEnum
String f(Kind kind) => kind.name;
''';
    await expectReportIn(mappersFile, source, 'kind.name');
  }

  Future<void> test_reports_name_in_settings() async {
    const source =
        '''
$kindEnum
String f(Kind kind) => kind.name;
''';
    await expectReportIn(settingsFile, source, 'kind.name');
  }

  Future<void> test_reports_name_on_a_field_in_domain() async {
    const source =
        '''
$kindEnum
class Box { Kind kind = Kind.a; }
String f(Box box) => box.kind.name;
''';
    await expectReportIn(domainFile, source, 'box.kind.name');
  }

  Future<void> test_reports_by_name() async {
    const source =
        '''
$kindEnum
extension EnumByName<T extends Enum> on Iterable<T> {
  T byName(String name) => first;
}
Kind f(String s) => Kind.values.byName(s);
''';
    await expectReportIn(domainFile, source, 'Kind.values.byName(s)');
  }

  Future<void> test_reports_indexing_values() async {
    const source =
        '''
$kindEnum
Kind f(int i) => Kind.values[i];
''';
    await expectReportIn(settingsFile, source, 'Kind.values[i]');
  }

  Future<void> test_allows_name_on_a_non_enum() async {
    await expectCleanIn(domainFile, '''
class Account { String name = ''; }
String f(Account account) => account.name;
''');
  }

  Future<void> test_allows_indexing_a_plain_list() async {
    await expectCleanIn(domainFile, '''
int f(List<int> values) => values[0];
''');
  }

  Future<void> test_allows_listing_values() async {
    await expectCleanIn(domainFile, '''
$kindEnum
int f() => Kind.values.length;
''');
  }

  Future<void> test_reports_name_in_ui_code() async {
    const source =
        '''
$kindEnum
String f(Kind kind) => kind.name;
''';
    await expectReportIn(uiFile, source, 'kind.name');
  }

  Future<void> test_reports_name_in_tests() async {
    const source =
        '''
$kindEnum
String f(Kind kind) => kind.name;
''';
    await expectReportIn(testFile, source, 'kind.name');
  }
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedEnumNameTest);
  });
}
