import 'package:spendwise_lints/src/rules/banned_route_arguments.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/lifecycle_rule_base.dart';

@reflectiveTest
class BannedRouteArgumentsTest extends LifecycleRuleTest {
  @override
  BannedRouteArguments createRule() => BannedRouteArguments();

  Future<void> test_reports_a_modal_route_arguments_cast() async {
    const source =
        '''
$lifecycleClasses
String f(BuildContext context) =>
    ModalRoute.of(context)!.settings.arguments as String;
''';
    await expectReportIn(uiFile, source, 'arguments', last: true);
  }

  Future<void> test_reports_arguments_on_a_settings_variable() async {
    const source =
        '''
$lifecycleClasses
Object? f(RouteSettings settings) => settings.arguments;
''';
    await expectReportIn(uiFile, source, 'arguments', last: true);
  }

  Future<void> test_reports_arguments_on_a_route_settings_getter() async {
    const source =
        '''
$lifecycleClasses
Object? f(Route route) => route.settings.arguments;
''';
    await expectReportIn(uiFile, source, 'arguments', last: true);
  }

  Future<void> test_reports_arguments_passed_to_route_settings() async {
    const source =
        '''
$lifecycleClasses
RouteSettings f() => RouteSettings(arguments: 1);
''';
    await expectReportIn(uiFile, source, 'arguments: 1', last: true);
  }

  Future<void> test_allows_route_settings_without_arguments() async {
    await expectCleanIn(uiFile, '''
$lifecycleClasses
RouteSettings f() => RouteSettings(name: 'plan');
''');
  }

  Future<void> test_allows_an_arguments_parameter_on_another_class() async {
    await expectCleanIn(uiFile, '''
$lifecycleClasses
class Invocation {
  Invocation({Object? arguments});
}
Invocation f() => Invocation(arguments: 1);
''');
  }

  Future<void> test_allows_arguments_on_an_unrelated_type() async {
    await expectCleanIn(uiFile, '''
$lifecycleClasses
class Call {
  Object? arguments;
}
Object? f(Call call) => call.arguments;
Object? g(Call? call) => (call)?.arguments;
''');
  }

  Future<void> test_ignores_files_outside_production_code() async {
    await expectCleanIn(testFile, '''
$lifecycleClasses
Object? f(RouteSettings settings) => settings.arguments;
''');
  }

  Future<void> test_reports_dot_shorthand_arguments() => expectReportIn(
    uiFile,
    '''
$lifecycleClasses
RouteSettings f() => .new(arguments: 1);
''',
    'arguments: 1',
    last: true,
  );
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedRouteArgumentsTest);
  });
}
