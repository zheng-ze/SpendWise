import 'package:spendwise_lints/src/rules/banned_async_for_each.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/type_rule_base.dart';

@reflectiveTest
class BannedAsyncForEachTest extends TypeRuleTest {
  @override
  BannedAsyncForEach createRule() => BannedAsyncForEach();

  Future<void> test_ignores_an_unqualified_call_to_an_own_for_each() async {
    await expectCleanIn(uiFile, '''
class A {
  void forEach(Object f) {}
  void g() {
    forEach(() async {});
  }
}
''');
  }

  Future<void> test_reports_an_async_closure_on_a_list() async {
    await expectReportIn(uiFile, '''
void f(List<int> a) {
  a.forEach((x) async {
    await Future<void>.value();
  });
}
''', 'forEach');
  }

  Future<void> test_reports_an_async_closure_on_a_map() async {
    await expectReportIn(domainFile, '''
void f(Map<int, int> a) {
  a.forEach((k, v) async {
    await Future<void>.value();
  });
}
''', 'forEach');
  }

  Future<void> test_reports_an_async_tear_off() async {
    await expectReportIn(uiFile, '''
Future<void> g(int x) async {}
void f(List<int> a) {
  a.forEach(g);
}
''', 'forEach');
  }

  Future<void> test_allows_a_synchronous_closure() async {
    await expectCleanIn(uiFile, '''
void f(List<int> a) {
  a.forEach((x) {});
}
''');
  }

  Future<void> test_allows_a_for_loop_with_await() async {
    await expectCleanIn(uiFile, '''
Future<void> f(List<int> a) async {
  for (final x in a) {
    await Future<void>.value(x);
  }
}
''');
  }

  Future<void> test_ignores_test_files() async {
    await expectCleanIn(testFile, '''
void f(List<int> a) {
  a.forEach((x) async {});
}
''');
  }

  Future<void> test_ignores_files_outside_lib_and_test() async {
    await expectCleanIn(outsideFile, '''
void f(List<int> a) {
  a.forEach((x) async {});
}
''');
  }

  Future<void> test_ignores_generated_files() async {
    await expectCleanIn(generatedFile, '''
void f(List<int> a) {
  a.forEach((x) async {});
}
''');
  }
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedAsyncForEachTest);
  });
}
