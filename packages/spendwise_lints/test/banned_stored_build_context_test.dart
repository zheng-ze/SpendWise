import 'package:spendwise_lints/src/rules/banned_stored_build_context.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/lifecycle_rule_base.dart';

@reflectiveTest
class BannedStoredBuildContextTest extends LifecycleRuleTest {
  @override
  BannedStoredBuildContext createRule() => BannedStoredBuildContext();

  String holderWith(String members) =>
      '''
$lifecycleClasses
class Holder {
  $members
}
''';

  Future<void> test_reports_an_instance_field() async {
    await expectReportIn(
      uiFile,
      holderWith('BuildContext heldContext = BuildContext();'),
      'heldContext',
      last: true,
    );
  }

  Future<void> test_reports_a_nullable_field() async {
    await expectReportIn(
      uiFile,
      holderWith('BuildContext? nullableContext;'),
      'nullableContext',
      last: true,
    );
  }

  Future<void> test_reports_a_late_field() async {
    await expectReportIn(
      uiFile,
      holderWith('late BuildContext lateContext;'),
      'lateContext',
      last: true,
    );
  }

  Future<void> test_reports_a_static_field() async {
    await expectReportIn(
      uiFile,
      holderWith('static BuildContext? staticContext;'),
      'staticContext',
      last: true,
    );
  }

  Future<void> test_reports_a_top_level_variable() async {
    await expectReportIn(
      uiFile,
      '''
$lifecycleClasses
BuildContext? topLevelContext;
''',
      'topLevelContext',
      last: true,
    );
  }

  Future<void> test_allows_a_function_field_returning_a_context() async {
    await expectCleanIn(
      uiFile,
      holderWith('''
final BuildContext? Function() navigatorContext;
  Holder(this.navigatorContext);'''),
    );
  }

  Future<void> test_allows_a_local_variable_and_parameter() async {
    await expectCleanIn(uiFile, '''
$lifecycleClasses
void use(BuildContext parameter) {
  final local = parameter;
  print(local);
}
''');
  }

  Future<void> test_allows_non_context_fields() async {
    await expectCleanIn(uiFile, holderWith('final int count = 0;'));
  }

  Future<void> test_ignores_test_files() async {
    await expectCleanIn(
      testFile,
      holderWith('BuildContext heldContext = BuildContext();'),
    );
  }

  Future<void> test_ignores_generated_files() async {
    await expectCleanIn(
      generatedFile,
      holderWith('BuildContext heldContext = BuildContext();'),
    );
  }

  Future<void> test_reports_a_primary_constructor_field() => expectReportIn(
    uiFile,
    '''
$lifecycleClasses
class Holder(final BuildContext stored);
''',
    'stored',
    last: true,
  );

  Future<void> test_allows_a_primary_constructor_parameter() =>
      expectCleanIn(uiFile, '''
$lifecycleClasses
class Holder(BuildContext passed);
''');
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedStoredBuildContextTest);
  });
}
