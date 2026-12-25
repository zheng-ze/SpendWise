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

  Future<void> test_reports_a_method_called_from_build() async {
    const source =
        '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  Widget build(BuildContext context) {
    schedule();
    return Widget();
  }

  void schedule() {
    WidgetsBinding.instance.addPostFrameCallback((_) {});
  }
}
''';
    await expectReportIn(uiFile, source, 'addPostFrameCallback', last: true);
  }

  Future<void> test_reports_a_top_level_function_called_from_build() async {
    const source =
        '''
$lifecycleClasses
void schedule() {
  WidgetsBinding.instance.addPostFrameCallback((_) {});
}
class Screen extends State<StatefulWidget> {
  Widget build(BuildContext context) {
    schedule();
    return Widget();
  }
}
''';
    await expectReportIn(uiFile, source, 'addPostFrameCallback', last: true);
  }

  Future<void> test_reports_a_helper_reached_through_another_helper() async {
    const source =
        '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  Widget build(BuildContext context) {
    first();
    return Widget();
  }

  void first() => second();

  void second() {
    first();
    WidgetsBinding.instance.addPostFrameCallback((_) {});
  }
}
''';
    await expectReportIn(uiFile, source, 'addPostFrameCallback', last: true);
  }

  Future<void> test_reports_a_local_function_called_from_build() async {
    const source =
        '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  Widget build(BuildContext context) {
    void schedule() {
      WidgetsBinding.instance.addPostFrameCallback((_) {});
    }

    schedule();
    return Widget();
  }
}
''';
    await expectReportIn(uiFile, source, 'addPostFrameCallback', last: true);
  }

  Future<void> test_reports_a_builder_tear_off() async {
    const source =
        '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  Widget build(BuildContext context) => Builder(builder: helper);

  Widget helper(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {});
    return Widget();
  }
}
''';
    await expectReportIn(uiFile, source, 'addPostFrameCallback', last: true);
  }

  Future<void> test_reports_a_this_qualified_builder_tear_off() async {
    const source =
        '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  Widget build(BuildContext context) => Builder(builder: this.helper);

  Widget helper(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {});
    return Widget();
  }
}
''';
    await expectReportIn(uiFile, source, 'addPostFrameCallback', last: true);
  }

  Future<void> test_reports_a_class_qualified_builder_tear_off() async {
    const source =
        '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  Widget build(BuildContext context) => Builder(builder: Screen.helper);

  static Widget helper(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {});
    return Widget();
  }
}
''';
    await expectReportIn(uiFile, source, 'addPostFrameCallback', last: true);
  }

  Future<void> test_allows_a_helper_called_only_from_a_callback() async {
    const source =
        '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  Widget build(BuildContext context) =>
      Button(onPressed: () => schedule());

  void schedule() {
    WidgetsBinding.instance.addPostFrameCallback((_) {});
  }
}
''';
    await expectCleanIn(uiFile, source);
  }

  Future<void> test_allows_a_callback_inside_a_helper() async {
    const source =
        '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  Widget build(BuildContext context) => helper();

  Widget helper() => Button(
    onPressed: () {
      WidgetsBinding.instance.addPostFrameCallback((_) {});
    },
  );
}
''';
    await expectCleanIn(uiFile, source);
  }

  Future<void> test_allows_a_helper_called_only_from_init_state() async {
    const source =
        '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  void initState() {
    schedule();
  }

  void schedule() {
    WidgetsBinding.instance.addPostFrameCallback((_) {});
  }

  Widget build(BuildContext context) => Widget();
}
''';
    await expectCleanIn(uiFile, source);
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
