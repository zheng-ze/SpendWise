import 'package:spendwise_lints/src/rules/banned_build_post_frame_callback.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/lifecycle_rule_base.dart';

@reflectiveTest
class BannedBuildPostFrameCallbackTest extends LifecycleRuleTest {
  @override
  BannedBuildPostFrameCallback createRule() => BannedBuildPostFrameCallback();

  Future<void> test_allows_other_calls_in_build() async {
    await expectCleanIn(uiFile, '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  Widget build(BuildContext context) {
    Theme.of(context);
    return Widget();
  }
}
''');
  }

  Future<void> test_reports_widgets_binding_in_build() async {
    const source =
        '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {});
    return Widget();
  }
}
''';
    await expectReportIn(uiFile, source, 'addPostFrameCallback', last: true);
  }

  Future<void> test_reports_scheduler_binding_in_build() async {
    const source =
        '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  Widget build(BuildContext context) {
    SchedulerBinding.instance.addPostFrameCallback((_) {});
    return Widget();
  }
}
''';
    await expectReportIn(uiFile, source, 'addPostFrameCallback', last: true);
  }

  Future<void> test_reports_inside_a_builder_callback_in_build() async {
    const source =
        '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  Widget build(BuildContext context) => Builder(
    builder: (context) {
      WidgetsBinding.instance.addPostFrameCallback((_) {});
      return Widget();
    },
  );
}
''';
    await expectReportIn(uiFile, source, 'addPostFrameCallback', last: true);
  }

  Future<void> test_allows_it_in_init_state() async {
    await expectCleanIn(uiFile, '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  void initState() {
    WidgetsBinding.instance.addPostFrameCallback((_) {});
  }

  Widget build(BuildContext context) => Widget();
}
''');
  }

  Future<void> test_allows_it_in_did_change_dependencies() async {
    await expectCleanIn(uiFile, '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  void didChangeDependencies() {
    SchedulerBinding.instance.addPostFrameCallback((_) {});
  }

  Widget build(BuildContext context) => Widget();
}
''');
  }

  Future<void> test_allows_it_in_an_ordinary_method() async {
    await expectCleanIn(uiFile, '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  void schedule() {
    WidgetsBinding.instance.addPostFrameCallback((_) {});
  }

  Widget build(BuildContext context) => Widget();
}
''');
  }

  Future<void> test_allows_it_in_an_on_pressed_callback_in_build() async {
    await expectCleanIn(uiFile, '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  Widget build(BuildContext context) => Button(
    onPressed: () {
      WidgetsBinding.instance.addPostFrameCallback((_) {});
    },
  );
}
''');
  }

  Future<void> test_ignores_a_registration_outside_production_code() =>
      expectCleanIn(testFile, '''
$lifecycleClasses
Widget build(BuildContext context) => Widget();
class Screen {
  Widget build(BuildContext context) {
    SchedulerBinding.instance.addPostFrameCallback((_) {});
    return Widget();
  }
}
''');
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedBuildPostFrameCallbackTest);
  });
}
