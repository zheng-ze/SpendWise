import 'package:spendwise_lints/src/rules/banned_dynamic.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/type_rule_base.dart';

@reflectiveTest
class BannedDynamicTest extends TypeRuleTest {
  @override
  BannedDynamic createRule() => BannedDynamic();

  @override
  void setUp() {
    newPackage('flutter').addFile('lib/widgets.dart', '''
class Route<T> {}
class ModalRoute<T> extends Route<T> {}
''');
    super.setUp();
  }

  Future<void> test_reports_only_the_alias_declaration_of_dynamic() async {
    await expectReportIn(uiFile, '''
typedef Loose = dynamic;
void f(Loose a) {}
''', 'dynamic');
  }

  Future<void> test_reports_a_dynamic_parameter() async {
    await expectReportIn(uiFile, '''
void f(dynamic a) {}
''', 'dynamic');
  }

  Future<void> test_reports_dynamic_in_a_map_type() async {
    await expectReportIn(domainFile, '''
Map<String, dynamic> f() => {};
''', 'dynamic');
  }

  Future<void> test_allows_dynamic_in_the_mappers() async {
    await expectCleanIn(mappersFile, '''
Map<String, dynamic> f() => {};
''');
  }

  Future<void> test_allows_dynamic_as_a_route_type_argument() async {
    newFile(uiFile, '''
import 'package:flutter/widgets.dart';
final List<ModalRoute<dynamic>> a = [];
Route<dynamic>? b;
''');
    await assertNoDiagnosticsInFile(uiFile);
  }

  Future<void> test_reports_dynamic_as_a_non_route_type_argument() async {
    await expectReportIn(uiFile, '''
class Holder<T> {}
Holder<dynamic>? a;
''', 'dynamic');
  }

  Future<void> test_ignores_object_nullable() async {
    await expectCleanIn(uiFile, '''
void f(Object? a) {}
''');
  }

  Future<void> test_ignores_test_files() async {
    await expectCleanIn(testFile, '''
void f(dynamic a) {}
''');
  }

  Future<void> test_ignores_files_outside_lib_and_test() async {
    await expectCleanIn(outsideFile, '''
void f(dynamic a) {}
''');
  }

  Future<void> test_ignores_generated_files() async {
    await expectCleanIn(generatedFile, '''
void f(dynamic a) {}
''');
  }
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedDynamicTest);
  });
}
