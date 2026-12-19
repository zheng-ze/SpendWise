import 'package:spendwise_lints/src/rules/banned_undisposed_field.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/lifecycle_rule_base.dart';

@reflectiveTest
class BannedUndisposedFieldTest extends LifecycleRuleTest {
  @override
  BannedUndisposedField createRule() => BannedUndisposedField();

  Future<void>
  test_reports_a_text_editing_controller_field_with_no_release() async {
    const source =
        '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  final leaked = TextEditingController();
  void dispose() {}
  Widget build(BuildContext context) => Widget();
}
''';
    await expectReportIn(uiFile, source, 'leaked');
  }

  Future<void> test_reports_a_scroll_controller_field_with_no_release() async {
    const source =
        '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  final leaked = ScrollController();
  void dispose() {}
  Widget build(BuildContext context) => Widget();
}
''';
    await expectReportIn(uiFile, source, 'leaked');
  }

  Future<void> test_reports_a_focus_node_field_with_no_release() async {
    const source =
        '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  final leaked = FocusNode();
  void dispose() {}
  Widget build(BuildContext context) => Widget();
}
''';
    await expectReportIn(uiFile, source, 'leaked');
  }

  Future<void>
  test_reports_a_animation_controller_field_with_no_release() async {
    const source =
        '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  final leaked = AnimationController(vsync: null);
  void dispose() {}
  Widget build(BuildContext context) => Widget();
}
''';
    await expectReportIn(uiFile, source, 'leaked');
  }

  Future<void> test_reports_a_timer_field_with_no_release() async {
    const source =
        '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  final leaked = Timer(Duration.zero, () {});
  void dispose() {}
  Widget build(BuildContext context) => Widget();
}
''';
    await expectReportIn(uiFile, source, 'leaked');
  }

  Future<void>
  test_reports_a_stream_subscription_field_with_no_release() async {
    const source =
        '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  final StreamSubscription<int> leaked = Stream<int>.empty().listen((_) {});
  void dispose() {}
  Widget build(BuildContext context) => Widget();
}
''';
    await expectReportIn(uiFile, source, 'leaked');
  }

  Future<void> test_reports_a_late_field_created_in_init_state() async {
    const source =
        '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  late TextEditingController leaked;
  void initState() {
    leaked = TextEditingController();
  }
  Widget build(BuildContext context) => Widget();
}
''';
    await expectReportIn(uiFile, source, 'leaked');
  }

  Future<void> test_reports_a_release_only_in_another_method() async {
    const source =
        '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  final leaked = TextEditingController();
  void close() {
    leaked.dispose();
  }
  void dispose() {}
  Widget build(BuildContext context) => Widget();
}
''';
    await expectReportIn(uiFile, source, 'leaked');
  }

  Future<void> test_reports_a_non_state_class_with_no_release() async {
    const source =
        '''
$lifecycleClasses
class Holder {
  final leaked = FocusNode();
  void dispose() {}
}
''';
    await expectReportIn(uiFile, source, 'leaked');
  }

  Future<void> test_reports_a_field_with_no_dispose_method() async {
    const source =
        '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  final leaked = FocusNode();

  Widget build(BuildContext context) => Widget();
}
''';
    await expectReportIn(uiFile, source, 'leaked');
  }

  Future<void> test_allows_a_field_released_with_dispose() async {
    await expectCleanIn(uiFile, '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  final leaked = TextEditingController();
  void dispose() {
    leaked.dispose();
  }
  Widget build(BuildContext context) => Widget();
}
''');
  }

  Future<void> test_allows_a_field_released_with_cancel() async {
    await expectCleanIn(uiFile, '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  final leaked = Timer(Duration.zero, () {});
  void dispose() {
    leaked.cancel();
  }
  Widget build(BuildContext context) => Widget();
}
''');
  }

  Future<void> test_allows_a_null_aware_release() async {
    await expectCleanIn(uiFile, '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  TextEditingController? leaked = TextEditingController();
  void dispose() {
    leaked?.dispose();
  }
  Widget build(BuildContext context) => Widget();
}
''');
  }

  Future<void> test_allows_a_this_release() async {
    await expectCleanIn(uiFile, '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  final leaked = TextEditingController();
  void dispose() {
    this.leaked.dispose();
  }
  Widget build(BuildContext context) => Widget();
}
''');
  }

  Future<void> test_allows_a_null_aware_this_release() async {
    await expectCleanIn(uiFile, '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  TextEditingController? leaked = TextEditingController();
  void dispose() {
    this.leaked?.dispose();
  }
  Widget build(BuildContext context) => Widget();
}
''');
  }

  Future<void> test_allows_a_late_field_released() async {
    await expectCleanIn(uiFile, '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  late TextEditingController leaked;
  void initState() {
    leaked = TextEditingController();
  }
  void dispose() {
    leaked.dispose();
  }
  Widget build(BuildContext context) => Widget();
}
''');
  }

  Future<void> test_allows_an_injected_field() async {
    await expectCleanIn(uiFile, '''
$lifecycleClasses
class Holder {
  final TextEditingController injected;
  Holder(this.injected);
}
''');
  }

  Future<void> test_allows_a_non_disposable_field() async {
    await expectCleanIn(uiFile, '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  final value = Random();

  Widget build(BuildContext context) => Widget();
}
''');
  }

  Future<void> test_allows_a_released_field_in_a_non_state_class() async {
    await expectCleanIn(uiFile, '''
$lifecycleClasses
class Holder {
  final leaked = FocusNode();
  void dispose() {
    leaked.dispose();
  }
}
''');
  }

  Future<void> test_ignores_test_files() async {
    await expectCleanIn(testFile, '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  final leaked = FocusNode();

  Widget build(BuildContext context) => Widget();
}
''');
  }
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedUndisposedFieldTest);
  });
}
