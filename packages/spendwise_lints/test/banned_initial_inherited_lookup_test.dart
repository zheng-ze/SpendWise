import 'package:spendwise_lints/src/rules/banned_initial_inherited_lookup.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/lifecycle_rule_base.dart';

@reflectiveTest
class BannedInitialInheritedLookupTest extends LifecycleRuleTest {
  @override
  BannedInitialInheritedLookup createRule() => BannedInitialInheritedLookup();

  String stateWith(String initStateBody, {String extra = ''}) =>
      '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  void initState() {
    $initStateBody
  }
  $extra
  Widget build(BuildContext context) => Widget();
}
''';

  Future<void> test_reports_theme_of_in_init_state() async {
    await expectReportOnName(
      uiFile,
      stateWith('Theme.of(context);'),
      'Theme.of(context);',
      'of',
    );
  }

  Future<void> test_reports_media_query_of_in_init_state() async {
    await expectReportOnName(
      uiFile,
      stateWith('MediaQuery.of(context);'),
      'MediaQuery.of(context);',
      'of',
    );
  }

  Future<void> test_reports_media_query_size_of_in_init_state() async {
    await expectReportOnName(
      uiFile,
      stateWith('MediaQuery.sizeOf(context);'),
      'MediaQuery.sizeOf(context);',
      'sizeOf',
    );
  }

  Future<void> test_reports_depend_on_inherited_widget_in_init_state() async {
    await expectReportOnName(
      uiFile,
      stateWith('context.dependOnInheritedWidgetOfExactType();'),
      'context.dependOnInheritedWidgetOfExactType();',
      'dependOnInheritedWidgetOfExactType',
    );
  }

  Future<void> test_allows_lookups_in_did_change_dependencies() async {
    await expectCleanIn(
      uiFile,
      stateWith(
        'super.initState();',
        extra: '''
  void didChangeDependencies() {
    Theme.of(context);
    MediaQuery.of(context);
    MediaQuery.sizeOf(context);
    context.dependOnInheritedWidgetOfExactType();
  }
''',
      ),
    );
  }

  Future<void> test_allows_lookups_in_build() async {
    await expectCleanIn(uiFile, '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  Widget build(BuildContext context) {
    Theme.of(context);
    MediaQuery.of(context);
    MediaQuery.sizeOf(context);
    context.dependOnInheritedWidgetOfExactType();
    return Widget();
  }
}
''');
  }

  Future<void> test_allows_a_lookup_inside_a_post_frame_callback() async {
    await expectCleanIn(
      uiFile,
      stateWith('''
SchedulerBinding.instance.addPostFrameCallback((_) {
      Theme.of(context);
      context.dependOnInheritedWidgetOfExactType();
    });'''),
    );
  }

  Future<void> test_allows_non_lookup_calls_in_init_state() async {
    await expectCleanIn(
      uiFile,
      stateWith('''
super.initState();
    print(context);
    load();'''),
    );
  }

  Future<void> test_allows_an_of_helper_that_takes_no_context() async {
    const source =
        '''
$lifecycleClasses
class Counter {
  static int of(int value) => value;
}
class Screen extends State<StatefulWidget> {
  void initState() {
    Counter.of(1);
  }
  Widget build(BuildContext context) => Widget();
}
''';
    await expectCleanIn(uiFile, source);
  }

  Future<void> test_ignores_a_non_state_class_with_init_state() async {
    await expectCleanIn(uiFile, '''
$lifecycleClasses
class Plain {
  BuildContext get context => BuildContext();
  void initState() {
    Theme.of(context);
  }
}
''');
  }

  Future<void> test_ignores_test_files() async {
    await expectCleanIn(testFile, stateWith('Theme.of(context);'));
  }
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedInitialInheritedLookupTest);
  });
}
