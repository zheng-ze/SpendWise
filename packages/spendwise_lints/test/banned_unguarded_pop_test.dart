import 'package:spendwise_lints/src/rules/banned_unguarded_pop.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/lifecycle_rule_base.dart';

@reflectiveTest
class BannedUnguardedPopTest extends LifecycleRuleTest {
  @override
  BannedUnguardedPop createRule() => BannedUnguardedPop();

  Future<void> test_reports_pop_after_an_await() async {
    const source =
        '''
$lifecycleClasses
Future<void> run(BuildContext context) async {
  await load();
  Navigator.of(context).pop();
}
''';
    await expectReportIn(uiFile, source, 'pop', last: true);
  }

  Future<void> test_reports_maybe_pop_after_an_await() async {
    const source =
        '''
$lifecycleClasses
Future<void> run(BuildContext context) async {
  await load();
  await Navigator.of(context).maybePop();
}
''';
    await expectReportIn(uiFile, source, 'maybePop', last: true);
  }

  Future<void> test_reports_pop_until_after_an_await() async {
    const source =
        '''
$lifecycleClasses
Future<void> run(NavigatorState navigator) async {
  await load();
  navigator.popUntil((_) => true);
}
''';
    await expectReportIn(uiFile, source, 'popUntil', last: true);
  }

  Future<void> test_reports_a_static_navigator_pop_after_an_await() async {
    const source =
        '''
$lifecycleClasses
Future<void> run(BuildContext context) async {
  await load();
  Navigator.pop(context);
}
''';
    await expectReportIn(uiFile, source, 'pop', last: true);
  }

  Future<void> test_reports_a_seam_push_after_an_await() async {
    const source =
        '''
$lifecycleClasses
Future<void> run(BuildContext context) async {
  await load();
  await pushAppRoute(context, Object());
}
''';
    await expectReportIn(uiFile, source, 'pushAppRoute', last: true);
  }

  Future<void> test_reports_pop_in_a_state_after_an_await() async {
    const source =
        '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  Future<void> run() async {
    await load();
    Navigator.of(context).pop();
  }
  Widget build(BuildContext context) => Widget();
}
''';
    await expectReportIn(uiFile, source, 'pop', last: true);
  }

  Future<void> test_reports_an_unrelated_if_after_the_await() async {
    const source =
        '''
$lifecycleClasses
Future<void> run(BuildContext context, bool flag) async {
  await load();
  if (flag) {
    Navigator.of(context).pop();
  }
}
''';
    await expectReportIn(uiFile, source, 'pop', last: true);
  }

  Future<void> test_allows_pop_without_an_await() async {
    await expectCleanIn(uiFile, '''
$lifecycleClasses
void run(BuildContext context) {
  Navigator.of(context).pop();
}
''');
  }

  Future<void> test_allows_pop_after_a_negated_context_mounted_return() async {
    await expectCleanIn(uiFile, '''
$lifecycleClasses
Future<void> run(BuildContext context) async {
  await load();
  if (!context.mounted) return;
  Navigator.of(context).pop();
}
''');
  }

  Future<void> test_allows_pop_inside_a_positive_context_mounted_if() async {
    await expectCleanIn(uiFile, '''
$lifecycleClasses
Future<void> run(BuildContext context) async {
  await load();
  if (context.mounted) {
    Navigator.of(context).pop();
  }
}
''');
  }

  Future<void> test_allows_pop_after_a_negated_state_mounted_return() async {
    await expectCleanIn(uiFile, '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  Future<void> run() async {
    await load();
    if (!mounted) return;
    Navigator.of(context).pop();
  }
  Widget build(BuildContext context) => Widget();
}
''');
  }

  Future<void> test_allows_a_seam_push_after_a_mounted_guard() async {
    await expectCleanIn(uiFile, '''
$lifecycleClasses
Future<void> run(BuildContext context) async {
  await load();
  if (!context.mounted) return;
  await pushAppRoute(context, Object());
}
''');
  }

  Future<void> test_allows_a_same_named_method_on_another_receiver() async {
    await expectCleanIn(uiFile, '''
$lifecycleClasses
class Helper {
  Future<void> pushAppRoute(BuildContext context, Object route) async {}
}
Future<void> run(BuildContext context, Helper helper) async {
  await load();
  await helper.pushAppRoute(context, Object());
}
''');
  }

  Future<void> test_allows_a_pop_before_the_await() async {
    await expectCleanIn(uiFile, '''
$lifecycleClasses
Future<void> run(BuildContext context) async {
  Navigator.of(context).pop();
  await load();
}
''');
  }

  Future<void> test_allows_an_await_inside_a_closure_only() async {
    await expectCleanIn(uiFile, '''
$lifecycleClasses
void run(BuildContext context) {
  final task = () async {
    await load();
  };
  Navigator.of(context).pop();
}
''');
  }

  Future<void> test_allows_other_navigator_calls_after_an_await() async {
    await expectCleanIn(uiFile, '''
$lifecycleClasses
Future<void> run(BuildContext context) async {
  await load();
  Navigator.of(context).canPop();
}
''');
  }

  Future<void> test_ignores_files_outside_production_code() async {
    await expectCleanIn(testFile, '''
$lifecycleClasses
Future<void> run(BuildContext context) async {
  await load();
  Navigator.of(context).pop();
}
''');
  }

  String runner(String body) =>
      '''
$lifecycleClasses
Future<Object> query() async => 1;
Future<bool> check() async => true;
Future<void> run(BuildContext context) async {
  $body
}
''';

  Future<void> test_reports_a_push_whose_argument_awaits() => expectReportIn(
    uiFile,
    runner('await pushAppRoute(context, await query());'),
    'pushAppRoute',
    last: true,
  );

  Future<void> test_allows_an_awaiting_disjunction_guard() => expectCleanIn(
    uiFile,
    runner('''
if (!await check() || !context.mounted) return;
  Navigator.of(context).pop();'''),
  );
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedUnguardedPopTest);
  });
}
