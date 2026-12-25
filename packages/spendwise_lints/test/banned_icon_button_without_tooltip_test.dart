import 'package:spendwise_lints/src/rules/banned_icon_button_without_tooltip.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/a11y_rule_base.dart';
import 'support/widget_rule_base.dart';

@reflectiveTest
class BannedIconButtonWithoutTooltipTest extends WidgetRuleTest {
  @override
  BannedIconButtonWithoutTooltip createRule() =>
      BannedIconButtonWithoutTooltip();

  Future<void> test_reports_an_icon_button_without_a_tooltip() async {
    const source =
        '''
$a11yClasses
Widget f() => IconButton(icon: Icon(1), onPressed: () {});
''';
    await expectReportIn(uiFile, source, 'IconButton', last: true);
  }

  Future<void> test_reports_a_named_constructor_without_a_tooltip() async {
    const source =
        '''
$a11yClasses
Widget f() => IconButton.filled(icon: Icon(1), onPressed: () {});
''';
    await expectReportIn(uiFile, source, 'IconButton.filled', last: true);
  }

  Future<void> test_reports_a_null_tooltip() async {
    const source =
        '''
$a11yClasses
Widget f() => IconButton(tooltip: null, icon: Icon(1));
''';
    await expectReportIn(uiFile, source, 'IconButton', last: true);
  }

  Future<void> test_allows_an_icon_button_with_a_tooltip() async {
    await expectCleanIn(uiFile, '''
$a11yClasses
Widget f() => IconButton(tooltip: 'Back', icon: Icon(1));
''');
  }

  Future<void> test_allows_a_named_constructor_with_a_tooltip() async {
    await expectCleanIn(uiFile, '''
$a11yClasses
Widget f() => IconButton.filled(tooltip: 'Back', icon: Icon(1));
''');
  }

  Future<void> test_ignores_other_widgets() async {
    await expectCleanIn(uiFile, '''
$a11yClasses
Widget f() => TextButton(child: Text('Back'));
''');
  }

  Future<void> test_ignores_test_files() async {
    await expectCleanIn(testFile, '''
$a11yClasses
Widget f() => IconButton(icon: Icon(1));
''');
  }

  Future<void> test_ignores_files_outside_the_ui() async {
    await expectCleanIn(nonUiAppFile, '''
$a11yClasses
Widget f() => IconButton(icon: Icon(1));
''');
  }

  Future<void> test_reports_a_dot_shorthand_icon_button() async {
    const source =
        '''
$a11yClasses
void f() {
  final IconButton button = .new(icon: Icon(1));
}
''';
    await expectReportIn(uiFile, source, 'new', last: true);
  }
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedIconButtonWithoutTooltipTest);
  });
}
