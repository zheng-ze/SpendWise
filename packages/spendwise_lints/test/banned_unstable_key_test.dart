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

  Future<void> test_reports_a_key_with_the_item_builder_index() async {
    const source =
        '''
$widgetClasses
Widget f() => ListView.builder(
  itemCount: 3,
  itemBuilder: (context, index) => Keyed(key: Key(index)),
);
''';
    await expectReportIn(uiFile, source, 'Key', last: true);
  }

  Future<void> test_reports_an_object_key_with_the_item_builder_index() async {
    const source =
        '''
$widgetClasses
Widget f() => ListView.builder(
  itemCount: 3,
  itemBuilder: (context, index) => Keyed(key: ObjectKey(index)),
);
''';
    await expectReportIn(uiFile, source, 'ObjectKey', last: true);
  }

  Future<void>
  test_reports_a_page_storage_key_with_the_item_builder_index() async {
    const source =
        '''
$widgetClasses
Widget f() => ListView.builder(
  itemCount: 3,
  itemBuilder: (context, index) => Keyed(key: PageStorageKey(index)),
);
''';
    await expectReportIn(uiFile, source, 'PageStorageKey', last: true);
  }

  Future<void> test_reports_the_separator_builder_index() async {
    const source =
        '''
$widgetClasses
Widget f() => ListView.separated(
  itemCount: 3,
  separatorBuilder: (context, index) => Keyed(key: ValueKey(index)),
);
''';
    await expectReportIn(uiFile, source, 'ValueKey', last: true);
  }

  Future<void> test_reports_the_generate_index() async {
    const source =
        '''
$widgetClasses
class Rows {
  static List<Widget> generate(int count, Widget Function(int) build) => [];
}
List<Widget> f() => Rows.generate(3, (i) => Keyed(key: ValueKey(i)));
''';
    await expectReportIn(uiFile, source, 'ValueKey', last: true);
  }

  Future<void> test_reports_the_list_generate_index() async {
    const source =
        '''
$widgetClasses
List<Widget> f() => List.generate(3, (i) => Keyed(key: ValueKey(i)));
''';
    await expectReportIn(uiFile, source, 'ValueKey', last: true);
  }

  Future<void> test_allows_a_stable_key_in_list_generate() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
List<Widget> f(List<String> ids) =>
    List.generate(ids.length, (i) => Keyed(key: ValueKey(ids[i])));
''');
  }

  Future<void> test_reports_the_map_indexed_position() async {
    const source =
        '''
$widgetClasses
List<Widget> f(List<String> ids) =>
    ids.mapIndexed((i, id) => Keyed(key: ValueKey(i)));
''';
    await expectReportIn(uiFile, source, 'ValueKey', last: true);
  }

  Future<void> test_allows_a_value_from_another_callback() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
List<Widget> f(List<int> ids) =>
    ids.map((n) => Keyed(key: ValueKey(n))).toList();
''');
  }

  Future<void> test_reports_the_indexed_position_of_a_field() async {
    const source =
        '''
$widgetClasses
class Box { final List<String> ids = []; }
List<Widget> f(Box box) => [
  for (final (i, id) in box.ids.indexed) Keyed(key: ValueKey(i)),
];
''';
    await expectReportIn(uiFile, source, 'ValueKey', last: true);
  }

  Future<void> test_reports_a_loop_counter_in_a_for_statement() async {
    const source =
        '''
$widgetClasses
void f(List<Widget> out) {
  for (var i = 0; i < 3; i++) {
    out.add(Keyed(key: ValueKey(i)));
  }
}
''';
    await expectReportIn(uiFile, source, 'ValueKey', last: true);
  }

  Future<void> test_reports_the_indexed_position_in_a_for_statement() async {
    const source =
        '''
$widgetClasses
void f(List<Widget> out, List<String> ids) {
  for (final (i, id) in ids.indexed) {
    out.add(Keyed(key: ValueKey(i)));
  }
}
''';
    await expectReportIn(uiFile, source, 'ValueKey', last: true);
  }

  Future<void> test_allows_a_first_field_from_a_non_indexed_loop() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
List<Widget> f(List<(int, String)> pairs) => [
  for (final (n, id) in pairs) Keyed(key: ValueKey(n)),
];
''');
  }

  Future<void> test_allows_a_non_int_loop_variable() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
List<Widget> f() => [
  for (var d = 0.5; d < 3; d += 1) Keyed(key: ValueKey(d)),
];
''');
  }

  Future<void> test_allows_a_shadowing_non_int_name() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
List<Widget> f() => [
  for (var i = 0; i < 3; i++)
    Holder(builder: (String i) => Keyed(key: ValueKey(i))),
];
''');
  }

  Future<void> test_allows_a_loop_counter_outside_a_local_function() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
List<Widget> f() => [
  for (var i = 0; i < 3; i++)
    Holder(
      builder: () {
        Widget local() => Keyed(key: ValueKey(i));
        return local();
      },
    ),
];
''');
  }

  Future<void> test_allows_a_global_key_outside_the_build_method() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
class Screen {
  Widget make() => Keyed(key: GlobalKey());
}
''');
  }

  Future<void> test_allows_a_global_key_in_a_local_function_in_build() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
class Screen {
  Widget build() {
    Widget local() => Keyed(key: GlobalKey());
    return local();
  }
}
''');
  }

  Future<void> test_allows_a_fresh_key_in_another_method_of_a_widget() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
class Screen {
  Widget other() => Keyed(key: UniqueKey());
}
''');
  }

  Future<void> test_allows_an_int_name_shadowing_a_non_int_counter() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
List<Widget> f() => [
  for (var d = 0.5; d < 3; d += 1)
    Holder(builder: (int d) => Keyed(key: ValueKey(d))),
];
''');
  }

  Future<void> test_reports_a_dot_shorthand_unique_key() async {
    const source =
        '''
$widgetClasses
class Screen {
  Widget build() {
    final UniqueKey key = .new();
    return Keyed(key: key);
  }
}
''';
    await expectReportIn(uiFile, source, 'new', last: true);
  }

  Future<void> test_reports_a_dot_shorthand_index_key() async {
    const source =
        '''
$widgetClasses
Widget f() => ListView.builder(
  itemBuilder: (context, index) {
    final ValueKey key = .new(index);
    return Keyed(key: key);
  },
);
''';
    await expectReportIn(uiFile, source, 'new', last: true);
  }

  Future<void> test_reports_the_sliver_delegate_index() async {
    const source =
        '''
$widgetClasses
Object f() => SliverChildBuilderDelegate(
  (context, index) => Keyed(key: ValueKey(index)),
);
''';
    await expectReportIn(uiFile, source, 'ValueKey', last: true);
  }

  Future<void> test_reports_the_position_of_an_indexed_record() async {
    const source =
        '''
$widgetClasses
List<Widget> f(List<String> ids) => [
  for (final e in ids.indexed) Keyed(key: ValueKey(e.\$1)),
];
''';
    await expectReportIn(uiFile, source, 'ValueKey', last: true);
  }

  Future<void> test_reports_the_position_of_a_mapped_indexed_record() async {
    const source =
        '''
$widgetClasses
List<Widget> f(List<String> ids) =>
    ids.indexed.map((e) => Keyed(key: ValueKey(e.\$1))).toList();
''';
    await expectReportIn(uiFile, source, 'ValueKey', last: true);
  }

  Future<void> test_reports_the_key_of_a_map_view_entry() async {
    const source =
        '''
$widgetClasses
List<Widget> f(List<String> ids) => [
  for (final e in ids.asMap().entries) Keyed(key: ValueKey(e.key)),
];
''';
    await expectReportIn(uiFile, source, 'ValueKey', last: true);
  }

  Future<void> test_reports_the_key_of_a_mapped_map_view_entry() async {
    const source =
        '''
$widgetClasses
List<Widget> f(List<String> ids) => ids
    .asMap()
    .entries
    .map((e) => Keyed(key: ValueKey('row-\${e.key}')))
    .toList();
''';
    await expectReportIn(uiFile, source, 'ValueKey', last: true);
  }

  Future<void> test_allows_the_item_of_an_indexed_record() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
List<Widget> f(List<String> ids) => [
  for (final e in ids.indexed) Keyed(key: ValueKey(e.\$2)),
  for (final e in ids.asMap().entries) Keyed(key: ValueKey(e.value)),
];
''');
  }

  Future<void> test_allows_the_key_of_a_data_map_entry() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
List<Widget> f(Map<int, String> byId) => [
  for (final e in byId.entries) Keyed(key: ValueKey(e.key)),
];
''');
  }

  Future<void> test_allows_the_first_field_of_a_data_record() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
List<Widget> f(List<(int, String)> pairs) =>
    pairs.map((e) => Keyed(key: ValueKey(e.\$1))).toList();
''');
  }

  Future<void> test_reports_every_key_class() async {
    const body = '''
class Screen {
  Widget build() => Keyed(key: UniqueKey());
}
class Other2 {
  Widget build() => Keyed(key: GlobalKey());
}
List<Object> f() => [
  for (var i = 0; i < 3; i++) ...[
    ValueKey(i),
    Key(i),
    ObjectKey(i),
    PageStorageKey(i),
  ],
];
''';
    await expectReportsIn(uiFile, widgetClasses, body, [
      'UniqueKey',
      'GlobalKey',
      'ValueKey',
      'Key',
      'ObjectKey',
      'PageStorageKey',
    ]);
  }
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedUnstableKeyTest);
  });
}
