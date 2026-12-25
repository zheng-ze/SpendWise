import 'package:spendwise_lints/src/rules/banned_raw_route.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/lifecycle_rule_base.dart';
import 'support/package_root.dart';

const _seamFile =
    '$checkedPackageRoot/app/lib/ui/common/navigation/app_page_route.dart';

@reflectiveTest
class BannedRawRouteTest extends LifecycleRuleTest {
  @override
  BannedRawRoute createRule() => BannedRawRoute();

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

  Future<void> expectCreationReported(String type) async {
    final source =
        '''
$lifecycleClasses
Object f() => $type(builder: 1);
''';
    await expectReportIn(uiFile, source, type, last: true);
  }

  Future<void> expectSubclassReported(String type) async {
    final source =
        '''
$lifecycleClasses
class Sample extends $type {}
''';
    await expectReportIn(uiFile, source, type, last: true);
  }

  Future<void> test_reports_navigator_of_push() =>
      expectCallReported('Navigator.of(context)', 'push');

  Future<void> test_reports_a_navigator_state_push() =>
      expectCallReported('navigator', 'push');

  Future<void> test_reports_navigator_of_pushReplacement() =>
      expectCallReported('Navigator.of(context)', 'pushReplacement');

  Future<void> test_reports_a_navigator_state_pushReplacement() =>
      expectCallReported('navigator', 'pushReplacement');

  Future<void> test_reports_navigator_of_pushAndRemoveUntil() =>
      expectCallReported('Navigator.of(context)', 'pushAndRemoveUntil');

  Future<void> test_reports_a_navigator_state_pushAndRemoveUntil() =>
      expectCallReported('navigator', 'pushAndRemoveUntil');

  Future<void> test_reports_navigator_of_replace() =>
      expectCallReported('Navigator.of(context)', 'replace');

  Future<void> test_reports_a_navigator_state_replace() =>
      expectCallReported('navigator', 'replace');

  Future<void> test_reports_navigator_of_replaceRouteBelow() =>
      expectCallReported('Navigator.of(context)', 'replaceRouteBelow');

  Future<void> test_reports_a_navigator_state_replaceRouteBelow() =>
      expectCallReported('navigator', 'replaceRouteBelow');

  Future<void> test_reports_navigator_of_restorablePush() =>
      expectCallReported('Navigator.of(context)', 'restorablePush');

  Future<void> test_reports_a_navigator_state_restorablePush() =>
      expectCallReported('navigator', 'restorablePush');

  Future<void> test_reports_navigator_of_restorablePushReplacement() =>
      expectCallReported('Navigator.of(context)', 'restorablePushReplacement');

  Future<void> test_reports_a_navigator_state_restorablePushReplacement() =>
      expectCallReported('navigator', 'restorablePushReplacement');

  Future<void> test_reports_navigator_of_restorablePushAndRemoveUntil() =>
      expectCallReported(
        'Navigator.of(context)',
        'restorablePushAndRemoveUntil',
      );

  Future<void> test_reports_a_navigator_state_restorablePushAndRemoveUntil() =>
      expectCallReported('navigator', 'restorablePushAndRemoveUntil');

  Future<void> test_reports_navigator_of_restorableReplace() =>
      expectCallReported('Navigator.of(context)', 'restorableReplace');

  Future<void> test_reports_a_navigator_state_restorableReplace() =>
      expectCallReported('navigator', 'restorableReplace');

  Future<void> test_reports_navigator_of_restorableReplaceRouteBelow() =>
      expectCallReported(
        'Navigator.of(context)',
        'restorableReplaceRouteBelow',
      );

  Future<void> test_reports_a_navigator_state_restorableReplaceRouteBelow() =>
      expectCallReported('navigator', 'restorableReplaceRouteBelow');

  Future<void> test_reports_a_static_navigator_push() async {
    const source =
        '''
$lifecycleClasses
Future<void> f(BuildContext context) => Navigator.push(context, Object());
''';
    await expectReportIn(uiFile, source, 'push', last: true);
  }

  Future<void> test_reports_creating_MaterialPageRoute() =>
      expectCreationReported('MaterialPageRoute');

  Future<void> test_reports_creating_CupertinoPageRoute() =>
      expectCreationReported('CupertinoPageRoute');

  Future<void> test_reports_creating_PageRouteBuilder() =>
      expectCreationReported('PageRouteBuilder');

  Future<void> test_reports_creating_DialogRoute() =>
      expectCreationReported('DialogRoute');

  Future<void> test_reports_creating_RawDialogRoute() =>
      expectCreationReported('RawDialogRoute');

  Future<void> test_reports_creating_MaterialPage() =>
      expectCreationReported('MaterialPage');

  Future<void> test_reports_creating_CupertinoPage() =>
      expectCreationReported('CupertinoPage');

  Future<void> test_reports_extending_MaterialPageRoute() =>
      expectSubclassReported('MaterialPageRoute');

  Future<void> test_reports_extending_CupertinoPageRoute() =>
      expectSubclassReported('CupertinoPageRoute');

  Future<void> test_reports_extending_PageRouteBuilder() =>
      expectSubclassReported('PageRouteBuilder');

  Future<void> test_reports_extending_DialogRoute() =>
      expectSubclassReported('DialogRoute');

  Future<void> test_reports_extending_RawDialogRoute() =>
      expectSubclassReported('RawDialogRoute');

  Future<void> test_reports_extending_MaterialPage() =>
      expectSubclassReported('MaterialPage');

  Future<void> test_reports_extending_CupertinoPage() =>
      expectSubclassReported('CupertinoPage');

  Future<void> test_reports_extending_PageRoute() =>
      expectSubclassReported('PageRoute');

  Future<void> test_allows_a_typed_route_class() async {
    await expectCleanIn(uiFile, '''
$lifecycleClasses
abstract class AppPageRoute extends Route {}
class PlanDetailRoute extends AppPageRoute {}
Object f() => PlanDetailRoute();
''');
  }

  Future<void> test_allows_a_modal_route_subclass() async {
    await expectCleanIn(uiFile, '''
$lifecycleClasses
class SheetRoute extends ModalRoute {}
''');
  }

  Future<void> test_allows_pop_and_can_pop() async {
    await expectCleanIn(uiFile, '''
$lifecycleClasses
void f(BuildContext context) {
  Navigator.of(context).pop();
  Navigator.of(context).canPop();
}
''');
  }

  Future<void> test_allows_push_on_another_receiver() async {
    await expectCleanIn(uiFile, '''
$lifecycleClasses
class Stack {
  void push(Object value) {}
}
void f(Stack stack) {
  stack.push(Object());
}
''');
  }

  Future<void> test_allows_the_route_seam() async {
    newFile(_seamFile, '''
$lifecycleClasses
abstract class AppPageRoute extends MaterialPageRoute {}
Future<void> push(NavigatorState navigator) => navigator.push();
Object f() => MaterialPageRoute(builder: 1);
''');
    await assertNoDiagnosticsInFile(_seamFile);
  }

  Future<void> test_ignores_files_outside_production_code() async {
    await expectCleanIn(testFile, '''
$lifecycleClasses
Object f() => MaterialPageRoute(builder: 1);
''');
  }

  Future<void> test_reports_a_dot_shorthand_route() => expectReportIn(
    uiFile,
    '''
$lifecycleClasses
MaterialPageRoute f() => .new();
''',
    'new',
    last: true,
  );
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedRawRouteTest);
  });
}
