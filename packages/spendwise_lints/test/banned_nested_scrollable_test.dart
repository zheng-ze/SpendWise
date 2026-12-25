import 'package:spendwise_lints/src/rules/banned_nested_scrollable.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/widget_rule_base.dart';

@reflectiveTest
class BannedNestedScrollableTest extends WidgetRuleTest {
  @override
  BannedNestedScrollable createRule() => BannedNestedScrollable();

  Future<void> test_reports_a_list_in_a_scroll_view() async {
    const source =
        '''
$widgetClasses
Widget f() => SingleChildScrollView(child: ListView());
''';
    await expectReportIn(uiFile, source, 'ListView', last: true);
  }

  Future<void> test_reports_a_scrollable_in_an_item_builder() async {
    const source =
        '''
$widgetClasses
Widget f() => ListView.builder(
  itemCount: 1,
  itemBuilder: (_, _) => SingleChildScrollView(),
);
''';
    await expectReportIn(uiFile, source, 'SingleChildScrollView', last: true);
  }

  Future<void> test_reports_two_horizontal_scrollables() async {
    const source =
        '''
$widgetClasses
Widget f() => SingleChildScrollView(
  scrollDirection: Axis.horizontal,
  child: ListView(scrollDirection: Axis.horizontal),
);
''';
    await expectReportIn(uiFile, source, 'ListView', last: true);
  }

  Future<void> test_allows_a_horizontal_list_in_a_vertical_one() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
Widget f() => SingleChildScrollView(
  child: ListView(scrollDirection: Axis.horizontal),
);
''');
  }

  Future<void> test_allows_a_single_scrollable() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
Widget f() => CustomScrollView(slivers: [Text()]);
''');
  }

  Future<void> test_allows_sibling_scrollables() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
Widget f() => CustomScrollView(slivers: [Text()]);
Widget g() => ListView();
''');
  }

  Future<void> test_ignores_generated_files() async {
    await expectCleanIn(generatedFile, '''
$widgetClasses
Widget f() => SingleChildScrollView(child: ListView());
''');
  }

  Future<void> test_reports_a_grid_in_a_scroll_view() async {
    const source =
        '''
$widgetClasses
Widget f() => SingleChildScrollView(child: GridView());
''';
    await expectReportIn(uiFile, source, 'GridView', last: true);
  }

  Future<void> test_reports_a_reorderable_list_in_a_scroll_view() async {
    const source =
        '''
$widgetClasses
Widget f() => SingleChildScrollView(child: ReorderableListView());
''';
    await expectReportIn(uiFile, source, 'ReorderableListView', last: true);
  }

  Future<void> test_reports_a_custom_scroll_view_in_a_scroll_view() async {
    const source =
        '''
$widgetClasses
Widget f() => SingleChildScrollView(child: CustomScrollView());
''';
    await expectReportIn(uiFile, source, 'CustomScrollView', last: true);
  }

  Future<void> test_reports_a_list_in_a_grid() async {
    const source =
        '''
$widgetClasses
Widget f() => GridView(children: [ListView()]);
''';
    await expectReportIn(uiFile, source, 'ListView', last: true);
  }

  Future<void> test_reports_a_list_in_a_custom_scroll_view() async {
    const source =
        '''
$widgetClasses
Widget f() => CustomScrollView(slivers: [ListView()]);
''';
    await expectReportIn(uiFile, source, 'ListView', last: true);
  }

  Future<void> test_reports_a_list_in_a_reorderable_list() async {
    const source =
        '''
$widgetClasses
Widget f() => ReorderableListView(children: [ListView()]);
''';
    await expectReportIn(uiFile, source, 'ListView', last: true);
  }

  Future<void> test_reports_two_explicit_vertical_scrollables() async {
    const source =
        '''
$widgetClasses
Widget f() => SingleChildScrollView(
  scrollDirection: Axis.vertical,
  child: ListView(scrollDirection: Axis.vertical),
);
''';
    await expectReportIn(uiFile, source, 'ListView', last: true);
  }

  Future<void> test_allows_a_vertical_list_in_a_horizontal_one() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
Widget f() => SingleChildScrollView(
  scrollDirection: Axis.horizontal,
  child: ListView(),
);
''');
  }

  Future<void>
  test_allows_an_explicit_vertical_list_in_a_horizontal_one() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
Widget f() => SingleChildScrollView(
  scrollDirection: Axis.horizontal,
  child: ListView(scrollDirection: Axis.vertical),
);
''');
  }

  Future<void> test_allows_a_scrollable_in_a_local_function() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
Widget f() => SingleChildScrollView(
  child: Holder(
    builder: () {
      Widget inner() => ListView();
      return inner();
    },
  ),
);
''');
  }

  Future<void> test_allows_a_non_scrollable_between_scrollables() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
Widget f() => Other(child: ListView());
''');
  }

  Future<void> test_allows_test_files() async {
    await expectCleanIn(testFile, '''
$widgetClasses
Widget f() => SingleChildScrollView(child: ListView());
''');
  }

  Future<void>
  test_allows_a_dot_shorthand_horizontal_list_in_a_vertical_one() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
Widget f() => ListView(children: [ListView(scrollDirection: .horizontal)]);
''');
  }

  Future<void> test_allows_a_scrollable_opened_from_a_callback() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
Widget f() => ListView.builder(
  itemBuilder: (_, _) => Tappable(
    onTap: () {
      final sheet = ListView();
    },
  ),
);
''');
  }

  Future<void>
  test_allows_a_scrollable_built_by_a_builder_inside_a_callback() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
void open(Widget Function() build) {}
Widget f() => ListView(
  children: [Tappable(onTap: () => open(() => ListView()))],
);
''');
  }

  Future<void> test_reports_a_scrollable_in_a_mapped_child() async {
    const source =
        '''
$widgetClasses
Widget f(List<int> xs) =>
    SingleChildScrollView(child: Column(children: xs.map((x) => ListView()).toList()));
''';
    await expectReportIn(uiFile, source, 'ListView', last: true);
  }

  Future<void> test_reports_two_dot_shorthand_horizontal_scrollables() async {
    const source =
        '''
$widgetClasses
Widget f() => SingleChildScrollView(
  scrollDirection: .horizontal,
  child: ListView(scrollDirection: .horizontal),
);
''';
    await expectReportIn(uiFile, source, 'ListView', last: true);
  }

  Future<void> test_reports_a_dot_shorthand_scrollable() async {
    const source =
        '''
$widgetClasses
void f() {
  final ListView inner = .new();
  final SingleChildScrollView outer = .new(child: inner);
  SingleChildScrollView(child: Padded(child: ListView()));
}
''';
    await expectReportIn(uiFile, source, 'ListView', last: true);
  }

  Future<void> test_reports_every_scrollable() async {
    const names = [
      'ListView',
      'GridView',
      'SingleChildScrollView',
      'CustomScrollView',
      'ReorderableListView',
    ];
    final body = [
      for (final (i, name) in names.indexed)
        'Widget f$i() => SingleChildScrollView(child: $name());',
    ].join('\n');
    final source = '$widgetClasses\n$body';
    newFile(uiFile, source);
    await assertDiagnosticsInFile(uiFile, [
      for (final name in names)
        lint(source.lastIndexOf('(child: $name()') + 8, name.length),
    ]);
  }
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedNestedScrollableTest);
  });
}
