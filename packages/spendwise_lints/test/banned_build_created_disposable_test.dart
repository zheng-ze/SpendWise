import 'package:spendwise_lints/src/rules/banned_build_created_disposable.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/lifecycle_rule_base.dart';

@reflectiveTest
class BannedBuildCreatedDisposableTest extends LifecycleRuleTest {
  @override
  BannedBuildCreatedDisposable createRule() => BannedBuildCreatedDisposable();

  Future<void> test_reports_a_text_editing_controller_created_in_build() async {
    const source =
        '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  Widget build(BuildContext context) {
    final value = TextEditingController();
    return Widget();
  }
}
''';
    await expectReportIn(uiFile, source, 'TextEditingController', last: true);
  }

  Future<void> test_reports_a_focus_node_created_in_build() async {
    const source =
        '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  Widget build(BuildContext context) {
    final value = FocusNode();
    return Widget();
  }
}
''';
    await expectReportIn(uiFile, source, 'FocusNode', last: true);
  }

  Future<void> test_reports_a_animation_controller_created_in_build() async {
    const source =
        '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  Widget build(BuildContext context) {
    final value = AnimationController(vsync: this);
    return Widget();
  }
}
''';
    await expectReportIn(uiFile, source, 'AnimationController', last: true);
  }

  Future<void> test_reports_a_timer_created_in_build() async {
    const source =
        '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  Widget build(BuildContext context) {
    final value = Timer(Duration.zero, () {});
    return Widget();
  }
}
''';
    await expectReportIn(uiFile, source, 'Timer', last: true);
  }

  Future<void> test_reports_a_periodic_timer_created_in_build() async {
    const source =
        '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  Widget build(BuildContext context) {
    final value = Timer.periodic(Duration.zero, (_) {});
    return Widget();
  }
}
''';
    await expectReportIn(uiFile, source, 'Timer.periodic', last: true);
  }

  Future<void> test_reports_a_stream_subscription_created_in_build() async {
    const source =
        '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  Widget build(BuildContext context) {
    final value = Stream<int>.empty().listen((_) {});
    return Widget();
  }
}
''';
    await expectReportIn(uiFile, source, 'listen', last: true);
  }

  Future<void> test_allows_a_stream_subscription_created_in_init_state() async {
    await expectCleanIn(uiFile, '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  void initState() {
    final value = Stream<int>.empty().listen((_) {});
  }
  Widget build(BuildContext context) => Widget();
}
''');
  }

  Future<void> test_reports_creation_inside_a_builder_callback() async {
    const source =
        '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  Widget build(BuildContext context) {
    return Builder(
      builder: (inner) {
        final value = TextEditingController();
        return Widget();
      },
    );
  }
}
''';
    await expectReportIn(uiFile, source, 'TextEditingController', last: true);
  }

  Future<void> test_allows_creation_in_init_state() async {
    await expectCleanIn(uiFile, '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  late TextEditingController value;
  void initState() {
    value = TextEditingController();
  }
  Widget build(BuildContext context) => Widget();
}
''');
  }

  Future<void> test_allows_creation_in_a_field_initializer() async {
    await expectCleanIn(uiFile, '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  final value = FocusNode();
  Widget build(BuildContext context) => Widget();
}
''');
  }

  Future<void> test_allows_creation_inside_an_on_pressed_callback() async {
    await expectCleanIn(uiFile, '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  Widget build(BuildContext context) {
    return Button(
      onPressed: () {
        final value = TextEditingController();
      },
    );
  }
}
''');
  }

  Future<void> test_allows_non_disposable_types_in_build() async {
    await expectCleanIn(uiFile, '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  Widget build(BuildContext context) {
    final value = Random();
    return Widget();
  }
}
''');
  }

  Future<void> test_ignores_test_files() async {
    await expectCleanIn(testFile, '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  Widget build(BuildContext context) {
    final value = TextEditingController();
    return Widget();
  }
}
''');
  }

  Future<void> test_ignores_generated_files() async {
    await expectCleanIn(generatedFile, '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  Widget build(BuildContext context) {
    final value = TextEditingController();
    return Widget();
  }
}
''');
  }

  String building(String body) =>
      '''
$lifecycleClasses
class Screen {
  Widget build(BuildContext context) {
    $body
    return Widget();
  }
}
''';

  Future<void> test_reports_a_dot_shorthand_controller() => expectReportIn(
    uiFile,
    building('TextEditingController value = .new();'),
    'new',
    last: true,
  );

  Future<void> test_reports_a_controller_created_in_map() => expectReportIn(
    uiFile,
    building('[1].map((value) => TextEditingController()).toList();'),
    'TextEditingController',
    last: true,
  );
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedBuildCreatedDisposableTest);
  });
}
