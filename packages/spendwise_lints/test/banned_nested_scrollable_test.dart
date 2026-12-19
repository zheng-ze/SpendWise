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
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedNestedScrollableTest);
  });
}
