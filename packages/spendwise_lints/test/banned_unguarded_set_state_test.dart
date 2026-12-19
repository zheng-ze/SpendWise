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
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedUnguardedSetStateTest);
  });
}
