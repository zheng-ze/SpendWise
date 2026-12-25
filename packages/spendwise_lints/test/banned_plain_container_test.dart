import 'package:spendwise_lints/src/rules/banned_plain_container.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/widget_rule_base.dart';

@reflectiveTest
class BannedPlainContainerTest extends WidgetRuleTest {
  @override
  BannedPlainContainer createRule() => BannedPlainContainer();

  Future<void> test_reports_a_container_that_only_sets_color() async {
    const source =
        '''
$widgetClasses
Widget f() => Container(color: 1, child: Text());
''';
    await expectReportIn(uiFile, source, 'Container', last: true);
  }

  Future<void> test_reports_a_container_that_only_pads() async {
    const source =
        '''
$widgetClasses
Widget f() => Container(padding: 1, child: Text());
''';
    await expectReportIn(uiFile, source, 'Container', last: true);
  }

  Future<void> test_allows_a_container_with_a_decoration() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
Widget f() => Container(decoration: 1, padding: 2, child: Text());
''');
  }

  Future<void> test_allows_a_container_with_a_transform() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
Widget f() => Container(transform: 1, child: Text());
''');
  }

  Future<void> test_ignores_test_files() async {
    await expectCleanIn(testFile, '''
$widgetClasses
Widget f() => Container(color: 1);
''');
  }

  Future<void> test_allows_a_container_with_a_foreground_decoration() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
Widget f() => Container(foregroundDecoration: 1, child: Text());
''');
  }

  Future<void> test_reports_a_dot_shorthand_container() async {
    const source =
        '''
$widgetClasses
void f() {
  final Container box = .new(color: 1);
}
''';
    await expectReportIn(uiFile, source, 'new', last: true);
  }
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedPlainContainerTest);
  });
}
