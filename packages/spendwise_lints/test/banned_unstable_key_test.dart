import 'package:spendwise_lints/src/rules/banned_unstable_key.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/widget_rule_base.dart';

@reflectiveTest
class BannedUnstableKeyTest extends WidgetRuleTest {
  @override
  BannedUnstableKey createRule() => BannedUnstableKey();

  Future<void> test_reports_a_unique_key_in_build() async {
    const source =
        '''
$widgetClasses
class Screen {
  Widget build() => Keyed(key: UniqueKey());
}
''';
    await expectReportIn(uiFile, source, 'UniqueKey', last: true);
  }

  Future<void> test_reports_a_global_key_in_build() async {
    const source =
        '''
$widgetClasses
class Screen {
  Widget build() {
    final key = GlobalKey();
    return Keyed(key: key);
  }
}
''';
    await expectReportIn(uiFile, source, 'GlobalKey', last: true);
  }

  Future<void> test_reports_a_key_in_a_callback_inside_build() async {
    const source =
        '''
$widgetClasses
class Screen {
  Widget build() => ListView.builder(
    itemCount: 1,
    itemBuilder: (_, _) => Keyed(key: UniqueKey()),
  );
}
''';
    await expectReportIn(uiFile, source, 'UniqueKey', last: true);
  }

  Future<void> test_allows_a_global_key_in_a_field() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
class Screen {
  final key = GlobalKey();
  Widget build() => Keyed(key: key);
}
''');
  }

  Future<void> test_allows_a_global_key_outside_build() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
GlobalKey makeKey() => GlobalKey();
''');
  }

  Future<void> test_reports_the_item_builder_index() async {
    const source =
        '''
$widgetClasses
Widget f() => ListView.builder(
  itemCount: 3,
  itemBuilder: (context, index) => Keyed(key: ValueKey(index)),
);
''';
    await expectReportIn(uiFile, source, 'ValueKey', last: true);
  }

  Future<void> test_reports_a_loop_counter() async {
    const source =
        '''
$widgetClasses
List<Widget> f() => [
  for (var i = 0; i < 3; i++) Keyed(key: ValueKey('row-\$i')),
];
''';
    await expectReportIn(uiFile, source, 'ValueKey', last: true);
  }

  Future<void> test_reports_the_indexed_position() async {
    const source =
        '''
$widgetClasses
List<Widget> f(List<String> ids) => [
  for (final (index, id) in ids.indexed) Keyed(key: ValueKey(index)),
];
''';
    await expectReportIn(uiFile, source, 'ValueKey', last: true);
  }

  Future<void> test_allows_a_key_from_the_item_id() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
List<Widget> f(List<String> ids) => [
  for (final (index, id) in ids.indexed) Keyed(key: ValueKey(id)),
];
''');
  }

  Future<void> test_allows_an_id_key_in_an_item_builder() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
Widget f(List<String> ids) => ListView.builder(
  itemCount: ids.length,
  itemBuilder: (context, index) => Keyed(key: ValueKey(ids[index])),
);
''');
  }

  Future<void> test_allows_test_files() async {
    await expectCleanIn(testFile, '''
$widgetClasses
class Screen {
  Widget build() => Keyed(key: UniqueKey());
}
''');
  }
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedUnstableKeyTest);
  });
}
