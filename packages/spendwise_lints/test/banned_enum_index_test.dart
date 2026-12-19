import 'package:spendwise_lints/src/rules/banned_enum_index.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/enum_rule_base.dart';

@reflectiveTest
class BannedEnumIndexTest extends EnumRuleTest {
  @override
  BannedEnumIndex createRule() => BannedEnumIndex();

  Future<void> test_reports_index_on_an_enum() async {
    const source =
        '''
$kindEnum
int f(Kind kind) => kind.index;
''';
    await expectReportIn(mappersFile, source, 'kind.index');
  }

  Future<void> test_reports_index_on_an_enum_field() async {
    const source =
        '''
$kindEnum
class Box { Kind kind = Kind.a; }
int f(Box box) => box.kind.index;
''';
    await expectReportIn(domainFile, source, 'box.kind.index');
  }

  Future<void> test_reports_index_on_a_nullable_enum() async {
    const source =
        '''
$kindEnum
int? f(Kind? kind) => kind?.index;
''';
    await expectReportIn(settingsFile, source, 'kind?.index');
  }

  Future<void> test_allows_index_as_a_list_position() async {
    await expectCleanIn(uiFile, '''
class Row { int index = 0; }
int f(Row row) => row.index;
''');
  }

  Future<void> test_allows_code() async {
    await expectCleanIn(domainFile, '''
enum Kind { a(0); const Kind(this.code); final int code; }
int f(Kind kind) => kind.code;
''');
  }

  Future<void> test_allows_index_in_ui_code() async {
    await expectCleanIn(uiFile, '''
$kindEnum
int f(Kind kind) => kind.index;
''');
  }

  Future<void> test_allows_index_in_tests() async {
    await expectCleanIn(testFile, '''
$kindEnum
int f(Kind kind) => kind.index;
''');
  }

  Future<void> test_ignores_generated_files() async {
    await expectCleanIn(generatedFile, '''
$kindEnum
int f(Kind kind) => kind.index;
''');
  }

  Future<void> test_reports_index_on_the_core_enum_type() async {
    const source = '''
int f(Enum e) => e.index;
''';
    await expectReportIn(domainFile, source, 'e.index');
  }

  Future<void> test_allows_index_on_a_non_enum_field() async {
    await expectCleanIn(uiFile, '''
class Row { int index = 0; }
class Box { Row row = Row(); }
int f(Box box) => box.row.index;
''');
  }

  Future<void> test_ignores_files_outside_lib_and_test() async {
    await expectCleanIn(outsideFile, '''
$kindEnum
int f(Kind kind) => kind.index;
''');
  }

  Future<void> test_allows_name_on_an_enum_field() async {
    await expectCleanIn(uiFile, '''
$kindEnum
class Box { Kind kind = Kind.a; }
String f(Box box) => box.kind.name;
''');
  }
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedEnumIndexTest);
  });
}
