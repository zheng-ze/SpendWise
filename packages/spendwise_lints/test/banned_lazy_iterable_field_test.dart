import 'package:spendwise_lints/src/rules/banned_lazy_iterable_field.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/type_rule_base.dart';

@reflectiveTest
class BannedLazyIterableFieldTest extends TypeRuleTest {
  @override
  BannedLazyIterableField createRule() => BannedLazyIterableField();

  Future<void> test_reports_an_iterable_field() async {
    await expectReportIn(
      uiFile,
      '''
class A {
  A(this.a);
  final Iterable<int> a;
}
''',
      'a',
      last: true,
    );
  }

  Future<void> test_reports_a_nullable_iterable_field() async {
    await expectReportIn(domainFile, '''
class A {
  Iterable<int>? items;
}
''', 'items');
  }

  Future<void> test_reports_an_inferred_iterable_field() async {
    await expectReportIn(uiFile, '''
class A {
  final a = [1].map((x) => x);
}
''', 'a = [1].map((x) => x)');
  }

  Future<void> test_allows_list_and_set_fields() async {
    await expectCleanIn(uiFile, '''
class A {
  final List<int> a = [];
  final Set<int> b = {};
}
''');
  }

  Future<void> test_ignores_an_iterable_parameter_and_getter() async {
    await expectCleanIn(uiFile, '''
class A {
  Iterable<int> get a => [];
  int f(Iterable<int> b) => b.length;
}
''');
  }

  Future<void> test_ignores_test_files() async {
    await expectCleanIn(testFile, '''
class A {
  final Iterable<int> a = [];
}
''');
  }

  Future<void> test_ignores_files_outside_lib_and_test() async {
    await expectCleanIn(outsideFile, '''
class A {
  final Iterable<int> a = [];
}
''');
  }

  Future<void> test_ignores_generated_files() async {
    await expectCleanIn(generatedFile, '''
class A {
  final Iterable<int> a = [];
}
''');
  }
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedLazyIterableFieldTest);
  });
}
