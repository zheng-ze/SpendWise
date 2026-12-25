import 'package:spendwise_lints/src/rules/banned_enum_name.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/enum_rule_base.dart';
import 'support/package_root.dart';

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

  Future<void> test_allows_name_in_ui_code() async {
    await expectCleanIn(uiFile, '''
$kindEnum
String f(Kind kind) => kind.name;
''');
  }

  Future<void> test_allows_name_in_tests() async {
    await expectCleanIn(testFile, '''
$kindEnum
String f(Kind kind) => kind.name;
''');
  }

  Future<void> test_allows_other_methods_on_values() async {
    await expectCleanIn(domainFile, '''
$kindEnum
void f() {
  Kind.values.toList();
  Kind.values.map((kind) => 1);
  Kind.values.where((kind) => true);
}
''');
  }

  Future<void> test_allows_by_name_on_a_non_enum_iterable() async {
    await expectCleanIn(domainFile, '''
extension IntByName on List<int> {
  int byName(String name) => 0;
}
int f(List<int> list) => list.byName('a');
''');
  }

  Future<void> test_allows_name_on_a_non_enum_field() async {
    await expectCleanIn(domainFile, '''
class Account { String name = ''; }
class Box { Account account = Account(); }
String f(Box box) => box.account.name;
''');
  }

  Future<void> test_allows_indexing_the_values_of_a_map() async {
    await expectCleanIn(domainFile, '''
$kindEnum
int f(Map<Kind, int> m) => m.values.first + m.values.toList()[0];
''');
  }

  Future<void> test_allows_indexing_a_list_of_enums() async {
    await expectCleanIn(domainFile, '''
$kindEnum
Kind f(List<Kind> kinds) => kinds[0];
''');
  }

  Future<void> test_allows_indexing_a_map_named_values() async {
    await expectCleanIn(domainFile, '''
$kindEnum
int f(Map<Kind, int> values) => values[Kind.a]!;
''');
  }

  Future<void> test_reports_indexing_values_through_an_import_prefix() async {
    newFile('$checkedPackageRoot/lib/holder.dart', kindEnum);
    const source = '''
import 'package:test/holder.dart' as holder;
holder.Kind f(int i) => holder.Kind.values[i];
''';
    await expectReportIn(settingsFile, source, 'holder.Kind.values[i]');
  }

  Future<void> test_reports_indexing_values_inside_the_enum() async {
    const source = '''
enum Kind {
  a;

  static Kind at(int i) => values[i];
}
''';
    await expectReportIn(domainFile, source, 'values[i]');
  }

  Future<void> test_ignores_generated_files() async {
    await expectCleanIn(generatedFile, '''
$kindEnum
String f(Kind kind) => kind.name;
''');
  }

  Future<void> test_ignores_files_outside_lib_and_test() async {
    await expectCleanIn(outsideFile, '''
$kindEnum
String f(Kind kind) => kind.name;
''');
  }

  Future<void> test_allows_index_on_an_enum_field() async {
    await expectCleanIn(domainFile, '''
$kindEnum
class Box { Kind kind = Kind.a; }
int f(Box box) => box.kind.index;
''');
  }

  Future<void> test_reports_an_implicit_name_in_an_extension() async {
    const source =
        '''
$kindEnum
extension X on Kind { String get c => name; }
''';
    await expectReportIn(domainFile, source, 'name');
  }

  Future<void> test_reports_name_in_a_pattern() async {
    const source =
        '''
$kindEnum
String f(Kind k) { final Kind(:name) = k; return name; }
''';
    await expectReportIn(domainFile, source, ':name');
  }

  Future<void> test_reports_a_dot_shorthand_values_lookup() async {
    const source =
        '''
$kindEnum
Kind f(int s) { Kind k = .values[s]; return k; }
''';
    await expectReportIn(domainFile, source, '.values[s]');
  }

  Future<void> test_reports_element_at_on_values() async {
    const source =
        '''
$kindEnum
Kind f(int s) => Kind.values.elementAt(s);
''';
    await expectReportIn(domainFile, source, 'Kind.values.elementAt(s)');
  }

  Future<void> test_allows_an_enum_with_its_own_name_field() async {
    await expectCleanIn(domainFile, '''
$kindEnum
enum Own { a('x'); const Own(this.name); final String name; String get c => name; }
String f(Own o) => o.name;
''');
  }

  Future<void> test_allows_element_at_on_another_list() async {
    await expectCleanIn(domainFile, '''
$kindEnum
Kind? f(List<Kind> values) => values.elementAt(0);
''');
  }
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedEnumNameTest);
  });
}
