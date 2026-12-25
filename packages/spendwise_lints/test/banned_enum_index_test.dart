import 'package:spendwise_lints/src/rules/banned_enum_index.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/path_rule_base.dart';

const _listMembers = '''
extension ListMembers<T> on List<T> {
  int lastIndexOf(T value) => 0;
}''';

@reflectiveTest
class BannedEnumIndexTest extends PathRuleTest {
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

  Future<void> test_reports_an_implicit_index_in_an_enum() async {
    const source =
        '''
$kindEnum
enum K2 { a; int get c => index; }
''';
    await expectReportIn(domainFile, source, 'index');
  }

  Future<void> test_reports_an_implicit_index_in_an_extension() async {
    const source =
        '''
$kindEnum
extension X on Kind { int get c => index; }
''';
    await expectReportIn(domainFile, source, 'index');
  }

  Future<void> test_reports_index_on_a_type_parameter() async {
    const source =
        '''
$kindEnum
int f<T extends Enum>(T k) => k.index;
''';
    await expectReportIn(domainFile, source, 'k.index');
  }

  Future<void> test_reports_index_in_a_pattern() async {
    const source =
        '''
$kindEnum
int f(Kind k) { final Kind(:index) = k; return index; }
''';
    await expectReportIn(domainFile, source, ':index');
  }

  Future<void> test_reports_index_of_on_values() async {
    const source =
        '''
$kindEnum
int f(Kind k) => Kind.values.indexOf(k);
''';
    await expectReportIn(domainFile, source, 'Kind.values.indexOf(k)');
  }

  Future<void> test_reports_last_index_of_on_values() async {
    const source =
        '''
$_listMembers
$kindEnum
int f(Kind k) => Kind.values.lastIndexOf(k);
''';
    await expectReportIn(domainFile, source, 'Kind.values.lastIndexOf(k)');
  }

  Future<void> test_allows_an_own_index_field_in_a_class() async {
    await expectCleanIn(domainFile, '''
$kindEnum
class Row { int index = 0; int get c => index; }
''');
  }

  Future<void> test_allows_index_of_on_another_list() async {
    await expectCleanIn(domainFile, '''
$kindEnum
int f(List<Kind> values, Kind k) => values.indexOf(k);
''');
  }
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedEnumIndexTest);
  });
}
