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

  String screen(String members) =>
      '''
$lifecycleClasses
TextEditingController? shared;
bool flag = true;
class Ref {
  void onDispose(void Function() callback) {}
}
class Search extends TextEditingController {}
class Screen extends State<StatefulWidget> {
  $members
  Widget build(BuildContext context) => Widget();
}
''';

  Future<void> expectLeak(String members) =>
      expectReportIn(uiFile, screen(members), 'leaked');

  Future<void> test_reports_a_cascaded_creation() => expectLeak(
    'late final leaked = AnimationController(vsync: this)..addListener(() {});',
  );

  Future<void> test_reports_an_if_null_creation() =>
      expectLeak('late final leaked = shared ?? TextEditingController();');

  Future<void> test_reports_a_parenthesised_creation() =>
      expectLeak('final leaked = (TextEditingController());');

  Future<void> test_reports_a_conditional_creation() =>
      expectLeak('final leaked = flag ? shared : TextEditingController();');

  Future<void> test_reports_a_dot_shorthand_creation() =>
      expectLeak('final TextEditingController leaked = .new();');

  Future<void> test_reports_a_constructor_initializer_creation() => expectLeak(
    'final TextEditingController leaked;\n'
    '  Screen() : leaked = TextEditingController();',
  );

  Future<void> test_reports_a_subclass_of_a_disposable_type() =>
      expectLeak('final leaked = Search();');

  Future<void> test_reports_a_field_left_out_of_a_release_loop() => expectLeak(
    'final first = FocusNode();\n'
    '  final leaked = FocusNode();\n'
    '  void dispose() {\n'
    '    for (final node in [first]) node.dispose();\n'
    '  }',
  );

  Future<void> test_allows_a_cascade_release() => expectCleanIn(
    uiFile,
    screen('''
final leaked = FocusNode();
  void dispose() {
    leaked..dispose();
  }'''),
  );

  Future<void> test_allows_a_release_in_a_helper_called_by_dispose() =>
      expectCleanIn(
        uiFile,
        screen('''
final first = FocusNode();
  final second = FocusNode();
  void dispose() {
    releaseFirst();
  }
  void releaseFirst() {
    first.dispose();
    this.releaseSecond();
  }
  void releaseSecond() {
    second.dispose();
  }'''),
      );

  Future<void> test_allows_a_release_in_a_loop_over_fields() => expectCleanIn(
    uiFile,
    screen('''
final first = FocusNode();
  final second = FocusNode();
  void dispose() {
    for (final node in [first, second]) {
      node.dispose();
    }
  }'''),
  );

  Future<void> test_allows_a_release_registered_with_on_dispose() =>
      expectCleanIn(
        uiFile,
        screen('''
final ref = Ref();
  Timer? timer;
  final controller = TextEditingController();
  final node = FocusNode();
  void start() {
    timer = Timer(Duration.zero, () {});
    ref.onDispose(() => timer?.cancel());
    ref.onDispose(controller.dispose);
    ref.onDispose(release);
  }
  void release() {
    node.dispose();
  }'''),
      );

  Future<void> test_allows_a_wrapper_that_releases_in_cancel() =>
      expectCleanIn(uiFile, '''
$lifecycleClasses
class Wrapper {
  Wrapper() : timer = Timer(Duration.zero, () {});
  final Timer timer;
  void cancel() => timer.cancel();
}
''');

  Future<void> test_reports_a_state_that_releases_only_in_cancel() =>
      expectLeak(
        'final leaked = FocusNode();\n'
        '  void cancel() {\n'
        '    leaked.dispose();\n'
        '  }',
      );

  Future<void> test_reports_a_field_released_only_by_a_shadowed_method() =>
      expectLeak(
        'final leaked = FocusNode();\n'
        '  void release() => leaked.dispose();\n'
        '  void dispose() {\n'
        '    void release() {}\n'
        '    release();\n'
        '  }',
      );
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedUndisposedFieldTest);
  });
}
