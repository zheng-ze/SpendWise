import 'package:spendwise_lints/src/rules/banned_utf16_string_access.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/type_rule_base.dart';

const _offsetSeamFile = '/home/pkg/app/lib/ui/format/text_offsets.dart';

@reflectiveTest
class BannedUtf16StringAccessTest extends TypeRuleTest {
  @override
  BannedUtf16StringAccess createRule() => BannedUtf16StringAccess();

  Future<void> test_reports_substring() async {
    await expectReportIn(uiFile, '''
String f(String s) => s.substring(1);
''', 's.substring(1)');
  }

  Future<void> test_reports_code_unit_at() async {
    await expectReportIn(domainFile, '''
int f(String s) => s.codeUnitAt(0);
''', 's.codeUnitAt(0)');
  }

  Future<void> test_reports_an_empty_split() async {
    await expectReportIn(uiFile, '''
List<String> f(String s) => s.split('');
''', "s.split('')");
  }

  Future<void> test_reports_length_on_a_prefixed_identifier() async {
    await expectReportIn(uiFile, '''
int f(String s) => s.length;
''', 's.length');
  }

  Future<void> test_reports_length_on_a_property_access() async {
    await expectReportIn(uiFile, '''
class Box {
  Box(this.text);
  final String text;
}
int f(Box b) => (b).text.length;
''', '(b).text.length');
  }

  Future<void> test_reports_code_units() async {
    await expectReportIn(uiFile, '''
List<int> f(String s) => s.codeUnits;
''', 's.codeUnits');
  }

  Future<void> test_reports_a_saved_substring_method() async {
    await expectReportIn(uiFile, '''
int Function(int) f(String s) => s.codeUnitAt;
''', 's.codeUnitAt');
    await expectReportIn(domainFile, '''
String Function(int) f(String s) => s.substring;
''', 's.substring');
  }

  Future<void> test_reports_a_saved_method_on_a_property_access() async {
    await expectReportIn(uiFile, '''
class Box {
  Box(this.text);
  final String text;
}
String Function(int) f(Box b) => (b).text.substring;
''', '(b).text.substring');
  }

  Future<void> test_allows_a_saved_method_on_another_type() async {
    await expectCleanIn(uiFile, '''
class Slice {
  String substring(int i) => '';
}
String Function(int) f(Slice s) => s.substring;
''');
  }

  Future<void> test_allows_a_non_empty_split() async {
    await expectCleanIn(uiFile, '''
List<String> f(String s) => s.split(',');
''');
  }

  Future<void> test_allows_split_without_arguments_on_other_types() async {
    await expectCleanIn(uiFile, '''
class Splitter {
  List<String> split() => [];
}
List<String> f(Splitter s) => s.split();
''');
  }

  Future<void> test_allows_length_and_substring_on_other_types() async {
    await expectCleanIn(uiFile, '''
int f(List<int> a) => a.length;
class Slice {
  String substring(int i) => '';
  int get length => 0;
}
int g(Slice s) => s.substring(0).isEmpty ? s.length : 0;
''');
  }

  Future<void> test_allows_the_offset_seam() async {
    await expectCleanIn(_offsetSeamFile, '''
int f(String s) => s.length;
''');
  }

  Future<void> test_ignores_test_files() async {
    await expectCleanIn(testFile, '''
int f(String s) => s.length;
''');
  }

  Future<void> test_ignores_files_outside_lib_and_test() async {
    await expectCleanIn(outsideFile, '''
int f(String s) => s.length;
''');
  }

  Future<void> test_ignores_generated_files() async {
    await expectCleanIn(generatedFile, '''
int f(String s) => s.length;
''');
  }
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedUtf16StringAccessTest);
  });
}
