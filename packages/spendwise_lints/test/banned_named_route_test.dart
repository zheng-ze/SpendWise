import 'package:spendwise_lints/src/rules/banned_named_route.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/lifecycle_rule_base.dart';

@reflectiveTest
class BannedNamedRouteTest extends LifecycleRuleTest {
  @override
  BannedNamedRoute createRule() => BannedNamedRoute();

  Future<void> expectCallReported(String receiver, String method) async {
    final source =
        '''
$lifecycleClasses
void f(BuildContext context, NavigatorState navigator) {
  $receiver.$method();
}
''';
    await expectReportIn(uiFile, source, method, last: true);
  }

  Future<void> expectArgumentReported(String host, String argument) async {
    final source =
        '''
$lifecycleClasses
Object f() => $host($argument: 1);
''';
    await expectReportIn(uiFile, source, '$argument: 1', last: true);
  }

  Future<void> test_reports_navigator_of_pushNamed() =>
      expectCallReported('Navigator.of(context)', 'pushNamed');

  Future<void> test_reports_a_navigator_state_pushNamed() =>
      expectCallReported('navigator', 'pushNamed');

  Future<void> test_reports_navigator_of_popAndPushNamed() =>
      expectCallReported('Navigator.of(context)', 'popAndPushNamed');

  Future<void> test_reports_a_navigator_state_popAndPushNamed() =>
      expectCallReported('navigator', 'popAndPushNamed');

  Future<void> test_reports_navigator_of_pushReplacementNamed() =>
      expectCallReported('Navigator.of(context)', 'pushReplacementNamed');

  Future<void> test_reports_a_navigator_state_pushReplacementNamed() =>
      expectCallReported('navigator', 'pushReplacementNamed');

  Future<void> test_reports_navigator_of_pushNamedAndRemoveUntil() =>
      expectCallReported('Navigator.of(context)', 'pushNamedAndRemoveUntil');

  Future<void> test_reports_a_navigator_state_pushNamedAndRemoveUntil() =>
      expectCallReported('navigator', 'pushNamedAndRemoveUntil');

  Future<void> test_reports_navigator_of_restorablePushNamed() =>
      expectCallReported('Navigator.of(context)', 'restorablePushNamed');

  Future<void> test_reports_a_navigator_state_restorablePushNamed() =>
      expectCallReported('navigator', 'restorablePushNamed');

  Future<void> test_reports_navigator_of_restorablePopAndPushNamed() =>
      expectCallReported('Navigator.of(context)', 'restorablePopAndPushNamed');

  Future<void> test_reports_a_navigator_state_restorablePopAndPushNamed() =>
      expectCallReported('navigator', 'restorablePopAndPushNamed');

  Future<void> test_reports_navigator_of_restorablePushReplacementNamed() =>
      expectCallReported(
        'Navigator.of(context)',
        'restorablePushReplacementNamed',
      );

  Future<void>
  test_reports_a_navigator_state_restorablePushReplacementNamed() =>
      expectCallReported('navigator', 'restorablePushReplacementNamed');

  Future<void> test_reports_navigator_of_restorablePushNamedAndRemoveUntil() =>
      expectCallReported(
        'Navigator.of(context)',
        'restorablePushNamedAndRemoveUntil',
      );

  Future<void>
  test_reports_a_navigator_state_restorablePushNamedAndRemoveUntil() =>
      expectCallReported('navigator', 'restorablePushNamedAndRemoveUntil');

  Future<void> test_reports_a_static_push_named() async {
    const source =
        '''
$lifecycleClasses
Future<void> f(BuildContext context) => Navigator.pushNamed(context, '/plans');
''';
    await expectReportIn(uiFile, source, 'pushNamed', last: true);
  }

  Future<void> test_reports_Navigator_onGenerateRoute() =>
      expectArgumentReported('Navigator', 'onGenerateRoute');

  Future<void> test_reports_Navigator_onUnknownRoute() =>
      expectArgumentReported('Navigator', 'onUnknownRoute');

  Future<void> test_reports_Navigator_initialRoute() =>
      expectArgumentReported('Navigator', 'initialRoute');

  Future<void> test_reports_MaterialApp_routes() =>
      expectArgumentReported('MaterialApp', 'routes');

  Future<void> test_reports_MaterialApp_onGenerateRoute() =>
      expectArgumentReported('MaterialApp', 'onGenerateRoute');

  Future<void> test_reports_MaterialApp_onUnknownRoute() =>
      expectArgumentReported('MaterialApp', 'onUnknownRoute');

  Future<void> test_reports_MaterialApp_initialRoute() =>
      expectArgumentReported('MaterialApp', 'initialRoute');

  Future<void> test_reports_CupertinoApp_routes() =>
      expectArgumentReported('CupertinoApp', 'routes');

  Future<void> test_reports_CupertinoApp_onGenerateRoute() =>
      expectArgumentReported('CupertinoApp', 'onGenerateRoute');

  Future<void> test_reports_CupertinoApp_onUnknownRoute() =>
      expectArgumentReported('CupertinoApp', 'onUnknownRoute');

  Future<void> test_reports_CupertinoApp_initialRoute() =>
      expectArgumentReported('CupertinoApp', 'initialRoute');

  Future<void> test_reports_WidgetsApp_routes() =>
      expectArgumentReported('WidgetsApp', 'routes');

  Future<void> test_reports_WidgetsApp_onGenerateRoute() =>
      expectArgumentReported('WidgetsApp', 'onGenerateRoute');

  Future<void> test_reports_WidgetsApp_onUnknownRoute() =>
      expectArgumentReported('WidgetsApp', 'onUnknownRoute');

  Future<void> test_reports_WidgetsApp_initialRoute() =>
      expectArgumentReported('WidgetsApp', 'initialRoute');

  Future<void> test_reports_creating_route_settings() async {
    const source =
        '''
$lifecycleClasses
Object f() => RouteSettings(name: 'plan');
''';
    await expectReportIn(uiFile, source, 'RouteSettings', last: true);
  }

  Future<void> test_allows_generating_initial_routes() async {
    await expectCleanIn(uiFile, '''
$lifecycleClasses
Object f() => Navigator(onGenerateInitialRoutes: 1);
Object g() => MaterialApp(home: 1);
''');
  }

  Future<void> test_allows_a_routes_argument_on_another_class() async {
    await expectCleanIn(uiFile, '''
$lifecycleClasses
class Itinerary {
  Itinerary({Object? routes, Object? initialRoute});
}
Object f() => Itinerary(routes: 1, initialRoute: 2);
''');
  }

  Future<void> test_allows_named_methods_on_another_receiver() async {
    await expectCleanIn(uiFile, '''
$lifecycleClasses
class Router {
  void pushNamed(String name) {}
}
void f(Router router) {
  router.pushNamed('/plans');
}
''');
  }

  Future<void> test_allows_push_pop_and_pop_until() async {
    await expectCleanIn(uiFile, '''
$lifecycleClasses
void f(BuildContext context) {
  Navigator.of(context).pop();
  Navigator.of(context).popUntil((_) => true);
}
''');
  }

  Future<void> test_ignores_files_outside_production_code() async {
    await expectCleanIn(testFile, '''
$lifecycleClasses
Object f() => RouteSettings(name: 'plan');
''');
  }

  Future<void> test_reports_dot_shorthand_route_settings() => expectReportIn(
    uiFile,
    '''
$lifecycleClasses
RouteSettings f() => .new(name: 'plan');
''',
    'new',
    last: true,
  );
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedNamedRouteTest);
  });
}
