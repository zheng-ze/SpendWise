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
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedDynamicListViewChildrenTest);
  });
}
