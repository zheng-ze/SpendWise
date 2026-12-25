import 'package:spendwise_lints/src/rules/banned_unguarded_set_state.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/lifecycle_rule_base.dart';

@reflectiveTest
class BannedUnguardedSetStateTest extends LifecycleRuleTest {
  @override
  BannedUnguardedSetState createRule() => BannedUnguardedSetState();

  Future<void> test_reports_set_state_after_an_await() async {
    const source =
        '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  Future<void> run(bool flag) async {
    await load();
    setState(() {});
  }
  Widget build(BuildContext context) => Widget();
}
''';
    await expectReportIn(uiFile, source, 'setState', last: true);
  }

  Future<void> test_reports_a_guard_only_before_an_earlier_await() async {
    const source =
        '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  Future<void> run(bool flag) async {
    await load();
    if (!mounted) return;
    await load();
    setState(() {});
  }
  Widget build(BuildContext context) => Widget();
}
''';
    await expectReportIn(uiFile, source, 'setState', last: true);
  }

  Future<void> test_reports_an_unrelated_if_after_the_await() async {
    const source =
        '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  Future<void> run(bool flag) async {
    await load();
    if (flag) {
      setState(() {});
    }
  }
  Widget build(BuildContext context) => Widget();
}
''';
    await expectReportIn(uiFile, source, 'setState', last: true);
  }

  Future<void> test_allows_set_state_after_a_negated_mounted_return() async {
    await expectCleanIn(uiFile, '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  Future<void> run(bool flag) async {
    await load();
    if (!mounted) return;
    setState(() {});
  }
  Widget build(BuildContext context) => Widget();
}
''');
  }

  Future<void>
  test_allows_set_state_after_a_negated_mounted_block_return() async {
    await expectCleanIn(uiFile, '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  Future<void> run(bool flag) async {
    await load();
    if (!mounted) {
      return;
    }
    setState(() {});
  }
  Widget build(BuildContext context) => Widget();
}
''');
  }

  Future<void> test_allows_set_state_after_a_positive_mounted_block() async {
    await expectCleanIn(uiFile, '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  Future<void> run(bool flag) async {
    await load();
    if (mounted) {
      setState(() {});
    }
  }
  Widget build(BuildContext context) => Widget();
}
''');
  }

  Future<void> test_allows_set_state_after_a_context_mounted_block() async {
    await expectCleanIn(uiFile, '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  Future<void> run(bool flag) async {
    await load();
    if (context.mounted) {
      setState(() {});
    }
  }
  Widget build(BuildContext context) => Widget();
}
''');
  }

  Future<void> test_allows_set_state_after_a_mounted_conjunction() async {
    await expectCleanIn(uiFile, '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  Future<void> run(bool flag) async {
    await load();
    if (mounted && flag) {
      setState(() {});
    }
  }
  Widget build(BuildContext context) => Widget();
}
''');
  }

  Future<void>
  test_allows_set_state_after_the_else_branch_of_a_negated_mounted() async {
    await expectCleanIn(uiFile, '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  Future<void> run(bool flag) async {
    await load();
    if (!mounted) {
      flag;
    } else {
      setState(() {});
    }
  }
  Widget build(BuildContext context) => Widget();
}
''');
  }

  Future<void> test_allows_set_state_with_no_await_before_it() async {
    await expectCleanIn(uiFile, '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  Future<void> run(bool flag) async {
    setState(() {});
    await load();
  }
  Widget build(BuildContext context) => Widget();
}
''');
  }

  Future<void> test_allows_set_state_in_a_non_async_method() async {
    await expectCleanIn(uiFile, '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  void run(bool flag) {
    setState(() {});
  }
  Widget build(BuildContext context) => Widget();
}
''');
  }

  Future<void> test_ignores_classes_that_do_not_extend_state() async {
    await expectCleanIn(uiFile, '''
$lifecycleClasses
class Plain {
  void setState(void Function() fn) {}
  Future<void> run() async {
    await load();
    setState(() {});
  }
}
''');
  }

  Future<void> test_ignores_an_await_inside_a_nested_closure() async {
    await expectCleanIn(uiFile, '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  Future<void> run(bool flag) async {
    final task = () async {
      await load();
    };
    setState(() {});
  }
  Widget build(BuildContext context) => Widget();
}
''');
  }

  String screen(String body) =>
      '''
$lifecycleClasses
Future<bool> check() async => true;
class Screen extends State<StatefulWidget> {
  Future<void> run(bool flag, real_async.Stream<int> stream) async {
    $body
  }
  Widget build(BuildContext context) => Widget();
}
''';

  Future<void> expectUnguarded(String body) =>
      expectReportIn(uiFile, screen(body), 'setState', last: true);

  Future<void> expectGuarded(String body) =>
      expectCleanIn(uiFile, screen(body));

  Future<void> test_reports_this_set_state() =>
      expectUnguarded('await load();\n    this.setState(() {});');

  Future<void> test_reports_set_state_inside_await_for() => expectUnguarded('''
await for (final value in stream) {
      setState(() {});
    }''');

  Future<void> test_reports_set_state_earlier_in_an_awaiting_loop() =>
      expectUnguarded('''
while (true) {
      setState(() {});
      await load();
    }''');

  Future<void> test_reports_set_state_in_a_for_each_closure() =>
      expectUnguarded('''
await load();
    [1].forEach((value) {
      setState(() {});
    });''');

  Future<void> test_reports_set_state_in_a_mixin_on_state() async {
    const source =
        '''
$lifecycleClasses
mixin Loader on State<StatefulWidget> {
  Future<void> run() async {
    await load();
    setState(() {});
  }
}
''';
    await expectReportIn(uiFile, source, 'setState', last: true);
  }

  Future<void> test_reports_a_guard_that_also_needs_another_condition() =>
      expectUnguarded('''
await load();
    if (!mounted && flag) return;
    setState(() {});''');

  Future<void> test_reports_a_disjunction_with_mounted() => expectUnguarded('''
await load();
    if (mounted || flag) {
      setState(() {});
    }''');

  Future<void> test_reports_set_state_in_a_catch_after_an_await() =>
      expectUnguarded('''
try {
      await load();
      if (!mounted) return;
    } on Exception {
      setState(() {});
    }''');

  Future<void> test_allows_an_awaiting_disjunction_guard() => expectGuarded('''
if (!await check() || !mounted) return;
    setState(() {});''');

  Future<void> test_allows_break_as_the_loop_exit() => expectGuarded('''
while (flag) {
      await load();
      if (!mounted) break;
      setState(() {});
    }''');

  Future<void> test_allows_continue_as_the_loop_exit() => expectGuarded('''
for (final value in [1, 2]) {
      await load();
      if (!mounted) continue;
      setState(() {});
    }''');

  Future<void> test_allows_throw_as_the_exit() => expectGuarded('''
await load();
    if (!mounted) throw Exception();
    setState(() {});''');

  Future<void> test_allows_an_await_only_in_the_other_branch() =>
      expectGuarded('''
if (flag) {
      await load();
    } else {
      setState(() {});
    }''');

  Future<void> test_allows_an_await_in_a_branch_that_returns() =>
      expectGuarded('''
if (flag) {
      await load();
      return;
    }
    setState(() {});''');

  Future<void> test_allows_an_else_that_returns() => expectGuarded('''
await load();
    if (mounted) {} else {
      return;
    }
    setState(() {});''');

  Future<void> test_allows_another_call_after_an_await() =>
      expectGuarded('await load();\n    print(flag);');

  Future<void> test_ignores_test_files() =>
      expectCleanIn(testFile, screen('await load();\n    setState(() {});'));

  Future<void> test_reports_a_case_after_an_awaited_guard() =>
      expectUnguarded('''
switch (flag) {
      case true when await check():
        return;
      case true:
        break;
      case false:
        break;
    }
    setState(() {});''');

  Future<void> test_reports_a_case_sharing_a_body_with_an_awaited_guard() =>
      expectUnguarded('''
switch (flag) {
      case true when await check():
      case false:
        setState(() {});
      case true:
        return;
    }''');

  Future<void> test_reports_an_unmatched_awaited_guard() => expectUnguarded('''
switch (1) {
      case 1 when await check():
        return;
    }
    setState(() {});''');

  Future<void> test_reports_a_switch_expression_after_an_awaited_guard() =>
      expectUnguarded('''
final _ = switch (flag) {
      true when await check() => throw Object(),
      _ => 1,
    };
    setState(() {});''');

  Future<void> test_allows_cases_with_guards_that_do_not_await() =>
      expectGuarded('''
switch (flag) {
      case true when 1 > 0:
        return;
      case true:
      case false:
        break;
    }
    setState(() {});''');
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedUnguardedSetStateTest);
  });
}
