import 'package:spendwise_lints/src/rules/banned_build_side_effect.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/lifecycle_rule_base.dart';

const _effects = '''
Random();
    Future.delayed(Duration.zero);
    load();
    Navigator.of(context).push(Object());
    showDialog();
    setState(() {});''';

const _reads = '''
Navigator.of(context).canPop();
    Theme.of(context);''';

@reflectiveTest
class BannedBuildSideEffectTest extends LifecycleRuleTest {
  @override
  BannedBuildSideEffect createRule() => BannedBuildSideEffect();

  String buildWith(String body, {String extra = ''}) =>
      '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  $extra
  Widget build(BuildContext context) {
    $body
    return Widget();
  }
}
''';

  String methodWith(String name, String body) =>
      '''
$lifecycleClasses
class Screen extends State<StatefulWidget> {
  void $name() {
    $body
  }
  Widget build(BuildContext context) => Widget();
}
''';

  Future<void> test_allows_push_on_a_non_navigator_in_build() async {
    const source =
        '''
$lifecycleClasses
class History {
  void push(int value) {}
}
class Screen extends State<StatefulWidget> {
  final history = History();
  Widget build(BuildContext context) {
    history.push(1);
    return Widget();
  }
}
''';
    await expectCleanIn(uiFile, source);
  }

  Future<void> test_reports_random_in_build() async {
    await expectReportOnName(
      uiFile,
      buildWith('Random();'),
      'Random();',
      'Random',
    );
  }

  Future<void> test_reports_a_delayed_future_in_build() async {
    await expectReportOnName(
      uiFile,
      buildWith('Future.delayed(Duration.zero);'),
      'Future.delayed(Duration.zero);',
      'Future.delayed',
    );
  }

  Future<void> test_reports_a_future_returning_call_in_build() async {
    await expectReportOnName(uiFile, buildWith('load();'), 'load();', 'load');
  }

  Future<void> test_reports_navigator_push_in_build() async {
    await expectReportOnName(
      uiFile,
      buildWith('Navigator.of(context).push(Object());'),
      'Navigator.of(context).push(Object());',
      'push',
    );
  }

  Future<void> test_reports_show_dialog_in_build() async {
    await expectReportOnName(
      uiFile,
      buildWith('showDialog();'),
      'showDialog();',
      'showDialog',
    );
  }

  Future<void> test_reports_set_state_in_build() async {
    await expectReportOnName(
      uiFile,
      buildWith('setState(() {});'),
      'setState(() {});',
      'setState',
    );
  }

  Future<void> test_allows_navigator_reads_and_theme_in_build() async {
    await expectCleanIn(uiFile, buildWith(_reads));
  }

  Future<void> test_allows_every_effect_in_an_on_pressed_callback() async {
    await expectCleanIn(
      uiFile,
      buildWith('''
final button = Button(onPressed: () {
      $_effects
    });
    print(button);'''),
    );
  }

  Future<void> test_reports_an_effect_in_a_builder_callback() async {
    await expectReportOnName(
      uiFile,
      buildWith('''
final inner = Builder(builder: (innerContext) {
      load();
      return Widget();
    });
    print(inner);'''),
      'load();',
      'load',
    );
  }

  Future<void> test_allows_every_effect_in_init_state() async {
    await expectCleanIn(uiFile, methodWith('initState', _effects));
  }

  Future<void> test_allows_every_effect_in_other_methods() async {
    await expectCleanIn(uiFile, methodWith('refresh', _effects));
  }

  Future<void> test_leaves_stream_listen_in_build_to_life_1() async {
    await expectCleanIn(
      uiFile,
      buildWith(
        'listen((_) {});',
        extra: 'Object listen(void Function(int) callback) => Object();',
      ),
    );
  }

  Future<void> test_leaves_timers_in_build_to_life_1() async {
    await expectCleanIn(
      uiFile,
      buildWith('''
Timer(Duration.zero, () {});'''),
    );
  }

  Future<void> test_ignores_test_files() async {
    await expectCleanIn(testFile, buildWith('load();'));
  }

  String builder(String returnType, String body) =>
      '''
$lifecycleClasses
class Loader {
  $returnType build() $body
}
''';

  Future<void> test_allows_await_in_an_async_notifier_build() => expectCleanIn(
    uiFile,
    builder('Future<void>', 'async {\n    await load();\n  }'),
  );

  Future<void> test_allows_a_future_from_a_future_or_build() => expectCleanIn(
    uiFile,
    builder('real_async.FutureOr<void>', '{\n    return load();\n  }'),
  );

  Future<void> test_reports_random_in_an_async_build() => expectReportIn(
    uiFile,
    builder('Future<void>', 'async {\n    Random();\n  }'),
    'Random',
    last: true,
  );

  Future<void> test_reports_this_set_state_in_build() => expectReportIn(
    uiFile,
    buildWith('this.setState(() {});'),
    'setState',
    last: true,
  );

  Future<void> test_reports_an_effect_in_a_map_callback() => expectReportIn(
    uiFile,
    buildWith('[1].map((value) => load()).toList();'),
    'load',
    last: true,
  );

  Future<void> test_reports_a_dot_shorthand_future() => expectReportIn(
    uiFile,
    buildWith('Future<void> pending = .delayed(Duration.zero);'),
    'delayed',
    last: true,
  );

  Future<void> test_reports_every_navigation_prefix() async {
    const names = [
      'pushQuietly',
      'popQuietly',
      'maybePopQuietly',
      'replaceQuietly',
      'removeQuietly',
    ];
    final methods = names.map((name) => 'void $name() {}').join('\n  ');
    for (final name in names) {
      final path = uiFile.replaceFirst('.dart', '_$name.dart');
      final call = 'Navigator.of(context).$name();';
      final source =
          '''
${buildWith(call)}
extension Quiet on NavigatorState {
  $methods
}
''';
      await expectReportIn(path, source, name);
    }
  }
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedBuildSideEffectTest);
  });
}
