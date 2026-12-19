import 'package:spendwise_lints/src/rules/banned_eager_scroll_column.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/widget_rule_base.dart';

@reflectiveTest
class BannedEagerScrollColumnTest extends WidgetRuleTest {
  @override
  BannedEagerScrollColumn createRule() => BannedEagerScrollColumn();

  Future<void> test_reports_a_collection_for() async {
    const source =
        '''
$widgetClasses
Widget f(List<int> ids) => SingleChildScrollView(
  child: Column(children: [for (final id in ids) Text()]),
);
''';
    await expectReportIn(uiFile, source, 'Column', last: true);
  }

  Future<void> test_reports_a_spread() async {
    const source =
        '''
$widgetClasses
Widget f(List<Widget> rows) => SingleChildScrollView(
  child: Column(children: [Text(), ...rows]),
);
''';
    await expectReportIn(uiFile, source, 'Column', last: true);
  }

  Future<void> test_reports_children_from_a_variable() async {
    const source =
        '''
$widgetClasses
Widget f(List<Widget> rows) =>
    SingleChildScrollView(child: Column(children: rows));
''';
    await expectReportIn(uiFile, source, 'Column', last: true);
  }

  Future<void> test_allows_static_literal_children() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
Widget f(bool extra) => SingleChildScrollView(
  child: Column(children: [Text(), if (extra) Text()]),
);
''');
  }

  Future<void> test_allows_a_loop_over_a_const_list() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
const ids = [1, 2, 3];
Widget f() => SingleChildScrollView(
  child: Column(children: [for (final (i, id) in ids.indexed) Text()]),
);
''');
  }

  Future<void> test_reports_a_loop_over_a_non_const_list() async {
    const source =
        '''
$widgetClasses
final ids = [1, 2, 3];
Widget f() => SingleChildScrollView(
  child: Column(children: [for (final id in ids) Text()]),
);
''';
    await expectReportIn(uiFile, source, 'Column', last: true);
  }

  Future<void> test_allows_a_horizontal_scroller() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
Widget f(List<Widget> rows) => SingleChildScrollView(
  scrollDirection: Axis.horizontal,
  child: Column(children: rows),
);
''');
  }

  Future<void> test_allows_a_dynamic_column_outside_a_scroll_view() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
Widget f(List<Widget> rows) => Column(children: rows);
''');
  }

  Future<void> test_ignores_test_files() async {
    await expectCleanIn(testFile, '''
$widgetClasses
Widget f(List<Widget> rows) =>
    SingleChildScrollView(child: Column(children: rows));
''');
  }

  Future<void> test_reports_an_explicit_vertical_direction() async {
    const source =
        '''
$widgetClasses
Widget f(List<Widget> rows) => SingleChildScrollView(
  scrollDirection: Axis.vertical,
  child: Column(children: rows),
);
''';
    await expectReportIn(uiFile, source, 'Column', last: true);
  }

  Future<void> test_reports_a_c_style_for_loop() async {
    const source =
        '''
$widgetClasses
Widget f() => SingleChildScrollView(
  child: Column(children: [for (var i = 0; i < 3; i++) Text()]),
);
''';
    await expectReportIn(uiFile, source, 'Column', last: true);
  }

  Future<void> test_allows_a_loop_over_a_list_literal() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
Widget f() => SingleChildScrollView(
  child: Column(children: [for (final id in [1, 2]) Text()]),
);
''');
  }

  Future<void> test_allows_another_widget_in_a_scroll_view() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
Widget f(List<Widget> rows) =>
    SingleChildScrollView(child: Other(children: rows));
''');
  }

  Future<void> test_allows_a_dynamic_column_in_another_widget() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
Widget f(List<Widget> rows) => Other(child: Column(children: rows));
''');
  }
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedEagerScrollColumnTest);
  });
}
