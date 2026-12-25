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

  Future<void> test_reports_a_for_inside_an_if() async {
    const source =
        '''
$widgetClasses
Widget f(bool b, List<int> xs) => SingleChildScrollView(child: Column(children: [if (b) for (final x in xs) Text()]));
''';
    await expectReportIn(uiFile, source, 'Column', last: true);
  }

  Future<void> test_reports_a_spread_inside_an_if() async {
    const source =
        '''
$widgetClasses
Widget f(bool b, List<Widget> xs) => SingleChildScrollView(child: Column(children: [if (b) ...xs]));
''';
    await expectReportIn(uiFile, source, 'Column', last: true);
  }

  Future<void> test_reports_a_spread_inside_an_else() async {
    const source =
        '''
$widgetClasses
Widget f(bool b, List<Widget> xs) => SingleChildScrollView(child: Column(children: [if (b) Text() else ...xs]));
''';
    await expectReportIn(uiFile, source, 'Column', last: true);
  }

  Future<void> test_reports_a_dynamic_spread_inside_a_fixed_loop() async {
    const source =
        '''
$widgetClasses
Widget f(List<Widget> xs) => SingleChildScrollView(child: Column(children: [for (final k in Kind.values) ...xs]));
''';
    await expectReportIn(uiFile, source, 'Column', last: true);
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
  return SingleChildScrollView(child: Column(children: rows));
}
''';
    await expectReportIn(uiFile, source, 'Column', last: true);
  }

  Future<void> test_reports_a_final_local_passed_elsewhere() async {
    const source =
        '''
$widgetClasses
void fill(List<Widget> rows) {}
Widget f() {
  final rows = <Widget>[];
  fill(rows);
  return SingleChildScrollView(child: Column(children: rows));
}
''';
    await expectReportIn(uiFile, source, 'Column', last: true);
  }

  Future<void> test_reports_a_non_final_local() async {
    const source =
        '''
$widgetClasses
Widget f(List<Widget> xs) {
  var rows = <Widget>[Text()];
  rows = xs;
  return SingleChildScrollView(child: Column(children: rows));
}
''';
    await expectReportIn(uiFile, source, 'Column', last: true);
  }

  Future<void> test_reports_mapped_dynamic_entries() async {
    const source =
        '''
$widgetClasses
Widget f(Map<int, int> m) => SingleChildScrollView(child: Column(children: [for (final e in m.entries) Text()]));
''';
    await expectReportIn(uiFile, source, 'Column', last: true);
  }

  Future<void> test_allows_a_loop_over_enum_values() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
Widget f() => SingleChildScrollView(child: Column(children: [for (final k in Kind.values) Text()]));
''');
  }

  Future<void> test_allows_mapped_enum_values() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
Widget f() => SingleChildScrollView(child: Column(children: Kind.values.map((k) => Text()).toList()));
''');
  }

  Future<void> test_allows_a_spread_list_literal() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
Widget f(bool b) => SingleChildScrollView(child: Column(children: [if (b) ...[Text(), Text()]]));
''');
  }

  Future<void> test_allows_const_members() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
class Box { static const rows = [1, 2]; }
const widgets = <Widget>[];
Widget f() => SingleChildScrollView(child: Column(children: [for (final x in Box.rows) Text(), ...widgets]));
Widget g() => SingleChildScrollView(child: Column(children: widgets));
''');
  }

  Future<void> test_allows_a_fixed_final_local() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
Widget f() {
  final ids = [1, 2];
  final rows = [Text(), Text()];
  return SingleChildScrollView(child: Column(children: [for (final (i, id) in ids.indexed) Text(), ...rows]));
}
''');
  }

  Future<void> test_reports_a_dot_shorthand_creation() async {
    const source =
        '''
$widgetClasses
void f(List<Widget> rows) {
  final Column list = .new(children: rows);
  SingleChildScrollView(child: list);
}
''';
    await expectReportIn(uiFile, source, 'new', last: true);
  }

  Future<void> test_reports_a_column_behind_padding() async {
    const source =
        '''
$widgetClasses
Widget f(List<Widget> xs) =>
    SingleChildScrollView(child: Padded(child: Column(children: xs)));
''';
    await expectReportIn(uiFile, source, 'Column', last: true);
  }

  Future<void> test_reports_a_column_held_in_a_local() async {
    const source =
        '''
$widgetClasses
Widget f(List<Widget> xs) {
  final column = Column(children: xs);
  return SingleChildScrollView(child: Padded(child: column));
}
''';
    await expectReportIn(uiFile, source, 'Column', last: true);
  }

  Future<void> test_reports_a_dot_shorthand_scroll_view() async {
    const source =
        '''
$widgetClasses
void f(List<Widget> xs) {
  final SingleChildScrollView view = .new(child: Column(children: xs));
}
''';
    await expectReportIn(uiFile, source, 'Column', last: true);
  }

  Future<void> test_allows_a_fixed_column_behind_padding() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
Widget f() =>
    SingleChildScrollView(child: Padded(child: Column(children: [Text()])));
''');
  }

  Future<void> test_allows_a_dot_shorthand_horizontal_scroller() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
Widget f(List<Widget> xs) => SingleChildScrollView(
  scrollDirection: .horizontal,
  child: Column(children: xs),
);
''');
  }

  Future<void> test_terminates_on_a_self_referencing_child() async {
    newFile(uiFile, '''
$widgetClasses
void f() {
  late final Widget a = Padded(child: a);
  SingleChildScrollView(child: a);
}
''');
    await resolveFile(convertPath(uiFile));
  }

  Future<void> test_terminates_on_self_referencing_children() async {
    newFile(uiFile, '''
$widgetClasses
void f() {
  late final List<Widget> a = [...a];
  SingleChildScrollView(child: Column(children: a));
}
''');
    await resolveFile(convertPath(uiFile));
  }
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedEagerScrollColumnTest);
  });
}
