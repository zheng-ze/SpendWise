import 'package:spendwise_lints/src/rules/banned_unsafe_element_access.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/type_rule_base.dart';

const _appFile = '/home/pkg/app/lib/sample.dart';
const _analysisFile = '/home/pkg/packages/analysis/lib/sample.dart';
const _ocrFile = '/home/pkg/packages/ocr/lib/sample.dart';
const _testSupportFile = '/home/pkg/packages/test_support/lib/sample.dart';

@reflectiveTest
class BannedUnsafeElementAccessTest extends TypeRuleTest {
  @override
  BannedUnsafeElementAccess createRule() => BannedUnsafeElementAccess();

  Future<void> test_reports_first_on_a_list() async {
    await expectReportIn(uiFile, '''
int f(List<int> a) => a.first;
''', 'first');
  }

  Future<void> test_reports_last_on_a_set() async {
    await expectReportIn(domainFile, '''
int f(Set<int> a) => a.last;
''', 'last');
  }

  Future<void> test_reports_single_on_an_iterable() async {
    await expectReportIn(uiFile, '''
int f(Iterable<int> a) => a.single;
''', 'single');
  }

  Future<void> test_reports_first_on_a_call_result() async {
    await expectReportIn(uiFile, '''
List<int> g() => [];
int f() => g().first;
''', 'first');
  }

  Future<void> test_reports_reduce() async {
    await expectReportIn(uiFile, '''
int f(List<int> a) => a.reduce((x, y) => x + y);
''', 'reduce');
  }

  Future<void> test_reports_element_at() async {
    await expectReportIn(uiFile, '''
int f(List<int> a) => a.elementAt(0);
''', 'elementAt');
  }

  Future<void> test_reports_first_after_an_emptiness_guard() async {
    await expectReportIn(uiFile, '''
int f(List<int> a) {
  if (a.isEmpty) return 0;
  return a.first;
}
''', 'first');
  }

  Future<void> test_allows_the_safe_alternatives() async {
    await expectCleanIn(uiFile, '''
int? f(List<int> a) => a.firstOrNull ?? a.lastOrNull ?? a.singleOrNull;
int g(List<int> a) => a.fold(0, (x, y) => x + y);
''');
  }

  Future<void> test_ignores_first_on_a_non_iterable() async {
    await expectCleanIn(uiFile, '''
class Pair {
  int get first => 1;
}
int f(Pair a) => a.first;
''');
  }

  Future<void> test_ignores_first_on_a_non_iterable_call_result() async {
    await expectCleanIn(uiFile, '''
class Pair {
  int get first => 1;
}
Pair g() => Pair();
int f() => g().first;
''');
  }

  Future<void> test_allows_safe_members_on_an_iterable_call_result() async {
    await expectCleanIn(uiFile, '''
List<int> g() => [];
int f() => g().length;
''');
  }

  Future<void> test_ignores_reduce_on_a_non_iterable() async {
    await expectCleanIn(uiFile, '''
class Folder {
  int reduce() => 1;
}
int f(Folder a) => a.reduce();
''');
  }

  Future<void> test_ignores_test_files() async {
    await expectCleanIn(testFile, '''
int f(List<int> a) => a.first;
''');
  }

  Future<void> test_ignores_files_outside_lib_and_test() async {
    await expectCleanIn(outsideFile, '''
int f(List<int> a) => a.first;
''');
  }

  Future<void> test_ignores_generated_files() async {
    await expectCleanIn(generatedFile, '''
int f(List<int> a) => a.first;
''');
  }

  Future<void> test_reports_an_implicit_first_on_a_list() async {
    await expectReportIn(uiFile, '''
extension on List<int> { int get h => first; }
''', 'first');
  }

  Future<void> test_reports_an_implicit_element_at() async {
    await expectReportIn(uiFile, '''
extension on Iterable<int> { int h() => elementAt(0); }
''', 'elementAt');
  }

  Future<void> test_allows_a_local_named_first() async {
    await expectCleanIn(uiFile, '''
extension on List<int> { int f() { const first = 1; return first; } }
''');
  }

  Future<void> test_allows_an_implicit_first_on_another_type() async {
    await expectCleanIn(uiFile, '''
class Box { int first = 1; int get h => first; }
''');
  }

  Future<void> test_reports_in_the_app_lib() async {
    await expectReportIn(_appFile, '''
int f(List<int> a) => a.first;
''', 'first');
  }

  Future<void> test_reports_in_domain_lib() async {
    await expectReportIn(domainFile, '''
int f(List<int> a) => a.first;
''', 'first');
  }

  Future<void> test_reports_in_analysis_lib() async {
    await expectReportIn(_analysisFile, '''
int f(List<int> a) => a.first;
''', 'first');
  }

  Future<void> test_reports_in_ocr_lib() async {
    await expectReportIn(_ocrFile, '''
int f(List<int> a) => a.first;
''', 'first');
  }

  Future<void> test_reports_in_test_support_lib() async {
    await expectReportIn(_testSupportFile, '''
int f(List<int> a) => a.first;
''', 'first');
  }
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedUnsafeElementAccessTest);
  });
}
