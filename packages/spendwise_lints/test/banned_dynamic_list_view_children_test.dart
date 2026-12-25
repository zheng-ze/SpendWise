import 'package:spendwise_lints/src/rules/banned_dynamic_list_view_children.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/widget_rule_base.dart';

@reflectiveTest
class BannedDynamicListViewChildrenTest extends WidgetRuleTest {
  @override
  BannedDynamicListViewChildren createRule() => BannedDynamicListViewChildren();

  Future<void> test_reports_children_from_a_variable() async {
    const source =
        '''
$widgetClasses
Widget f(List<Widget> rows) => ListView(children: rows);
''';
    await expectReportIn(uiFile, source, 'ListView', last: true);
  }

  Future<void> test_reports_a_spread() async {
    const source =
        '''
$widgetClasses
Widget f(List<Widget> rows) => ListView(children: [Text(), ...rows]);
''';
    await expectReportIn(uiFile, source, 'ListView', last: true);
  }

  Future<void> test_reports_a_collection_for() async {
    const source =
        '''
$widgetClasses
Widget f(List<int> ids) => ListView(children: [for (final id in ids) Text()]);
''';
    await expectReportIn(uiFile, source, 'ListView', last: true);
  }

  Future<void> test_reports_a_mapped_list() async {
    const source =
        '''
$widgetClasses
Widget f(List<int> ids) =>
    ListView(children: ids.map((id) => Text()).toList());
''';
    await expectReportIn(uiFile, source, 'ListView', last: true);
  }

  Future<void> test_allows_static_literal_children() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
Widget f(bool extra) => ListView(children: [Text(), if (extra) Text()]);
''');
  }

  Future<void> test_allows_a_builder() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
Widget f() => ListView.builder(itemCount: 1, itemBuilder: (_, _) => Text());
''');
  }

  Future<void> test_allows_a_list_view_without_children() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
Widget f() => ListView();
''');
  }

  Future<void> test_ignores_generated_files() async {
    await expectCleanIn(generatedFile, '''
$widgetClasses
Widget f(List<Widget> rows) => ListView(children: rows);
''');
  }

  Future<void> test_reports_a_c_style_for_loop() async {
    const source =
        '''
$widgetClasses
Widget f() => ListView(children: [for (var i = 0; i < 3; i++) Text()]);
''';
    await expectReportIn(uiFile, source, 'ListView', last: true);
  }

  Future<void> test_allows_a_loop_over_a_list_literal() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
Widget f() => ListView(children: [for (final id in [1, 2]) Text()]);
''');
  }

  Future<void>
  test_reports_a_loop_over_the_indexed_property_of_a_field() async {
    const source =
        '''
$widgetClasses
class Box { final List<int> ids = [1]; }
Widget f(Box box) =>
    ListView(children: [for (final (i, id) in box.ids.indexed) Text()]);
''';
    await expectReportIn(uiFile, source, 'ListView', last: true);
  }

  Future<void> test_allows_a_const_list_looped_by_index() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
const ids = [1, 2];
Widget f() => ListView(children: [for (final (i, id) in ids.indexed) Text()]);
''');
  }

  Future<void> test_ignores_other_list_constructors_children() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
Widget f(List<Widget> rows) => Other(children: rows);
''');
  }

  Future<void> test_allows_test_files() async {
    await expectCleanIn(testFile, '''
$widgetClasses
Widget f(List<Widget> rows) => ListView(children: rows);
''');
  }

  Future<void> test_reports_a_for_inside_an_if() async {
    const source =
        '''
$widgetClasses
Widget f(bool b, List<int> xs) => ListView(children: [if (b) for (final x in xs) Text()]);
''';
    await expectReportIn(uiFile, source, 'ListView', last: true);
  }

  Future<void> test_reports_a_spread_inside_an_if() async {
    const source =
        '''
$widgetClasses
Widget f(bool b, List<Widget> xs) => ListView(children: [if (b) ...xs]);
''';
    await expectReportIn(uiFile, source, 'ListView', last: true);
  }

  Future<void> test_reports_a_spread_inside_an_else() async {
    const source =
        '''
$widgetClasses
Widget f(bool b, List<Widget> xs) => ListView(children: [if (b) Text() else ...xs]);
''';
    await expectReportIn(uiFile, source, 'ListView', last: true);
  }

  Future<void> test_reports_a_dynamic_spread_inside_a_fixed_loop() async {
    const source =
        '''
$widgetClasses
Widget f(List<Widget> xs) => ListView(children: [for (final k in Kind.values) ...xs]);
''';
    await expectReportIn(uiFile, source, 'ListView', last: true);
  }

  Future<void> test_reports_a_grown_final_local() async {
    const source =
        '''
$widgetClasses
Widget f(List<int> xs) {
  final rows = <Widget>[];
  for (final x in xs) {
    rows.add(Text());
  }
  return ListView(children: rows);
}
''';
    await expectReportIn(uiFile, source, 'ListView', last: true);
  }

  Future<void> test_reports_a_final_local_passed_elsewhere() async {
    const source =
        '''
$widgetClasses
void fill(List<Widget> rows) {}
Widget f() {
  final rows = <Widget>[];
  fill(rows);
  return ListView(children: rows);
}
''';
    await expectReportIn(uiFile, source, 'ListView', last: true);
  }

  Future<void> test_reports_a_non_final_local() async {
    const source =
        '''
$widgetClasses
Widget f(List<Widget> xs) {
  var rows = <Widget>[Text()];
  rows = xs;
  return ListView(children: rows);
}
''';
    await expectReportIn(uiFile, source, 'ListView', last: true);
  }

  Future<void> test_reports_mapped_dynamic_entries() async {
    const source =
        '''
$widgetClasses
Widget f(Map<int, int> m) => ListView(children: [for (final e in m.entries) Text()]);
''';
    await expectReportIn(uiFile, source, 'ListView', last: true);
  }

  Future<void> test_allows_a_loop_over_enum_values() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
Widget f() => ListView(children: [for (final k in Kind.values) Text()]);
''');
  }

  Future<void> test_allows_mapped_enum_values() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
Widget f() => ListView(children: Kind.values.map((k) => Text()).toList());
''');
  }

  Future<void> test_allows_a_spread_list_literal() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
Widget f(bool b) => ListView(children: [if (b) ...[Text(), Text()]]);
''');
  }

  Future<void> test_allows_const_members() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
class Box { static const rows = [1, 2]; }
const widgets = <Widget>[];
Widget f() => ListView(children: [for (final x in Box.rows) Text(), ...widgets]);
Widget g() => ListView(children: widgets);
''');
  }

  Future<void> test_allows_a_fixed_final_local() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
Widget f() {
  final ids = [1, 2];
  final rows = [Text(), Text()];
  return ListView(children: [for (final (i, id) in ids.indexed) Text(), ...rows]);
}
''');
  }

  Future<void> test_reports_a_dot_shorthand_creation() async {
    const source =
        '''
$widgetClasses
void f(List<Widget> rows) {
  final ListView list = .new(children: rows);
}
''';
    await expectReportIn(uiFile, source, 'new', last: true);
  }

  Future<void> test_reports_a_list_handed_to_a_helper_by_name() async {
    const source =
        '''
$widgetClasses
void fill({List<Widget>? rows}) {}
Widget f() {
  final rows = <Widget>[];
  fill(rows: rows);
  return ListView(children: rows);
}
''';
    await expectReportIn(uiFile, source, 'ListView', last: true);
  }
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedDynamicListViewChildrenTest);
  });
}
