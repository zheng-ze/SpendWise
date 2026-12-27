import 'package:spendwise_lints/src/rules/banned_inert_semantics_button.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/a11y_rule_base.dart';
import 'support/widget_rule_base.dart';

@reflectiveTest
class BannedInertSemanticsButtonTest extends WidgetRuleTest {
  @override
  BannedInertSemanticsButton createRule() => BannedInertSemanticsButton();

  Future<void> test_reports_an_excluding_button_without_a_tap() async {
    const body = '''
Widget f() => Semantics(
  button: true,
  excludeSemantics: true,
  child: InkWell(onTap: () {}),
);
''';
    await expectReportsIn(uiFile, a11yClasses, body, ['Semantics']);
  }

  Future<void> test_reports_a_conditional_button_without_a_tap() async {
    const body = '''
Widget f(bool on) => Semantics(button: on, excludeSemantics: true);
''';
    await expectReportsIn(uiFile, a11yClasses, body, ['Semantics']);
  }

  Future<void> test_reports_a_conditionally_enabled_button() async {
    const body = '''
Widget f(bool on) =>
    Semantics(button: true, enabled: on, excludeSemantics: true);
''';
    await expectReportsIn(uiFile, a11yClasses, body, ['Semantics']);
  }

  Future<void> test_reports_a_null_tap() async {
    const body = '''
Widget f() => Semantics(button: true, excludeSemantics: true, onTap: null);
''';
    await expectReportsIn(uiFile, a11yClasses, body, ['Semantics']);
  }

  Future<void> test_allows_an_excluding_button_with_a_tap() async {
    await expectCleanIn(uiFile, '''
$a11yClasses
Widget f() => Semantics(button: true, excludeSemantics: true, onTap: () {});
''');
  }

  Future<void> test_allows_an_excluding_button_with_a_long_press() async {
    await expectCleanIn(uiFile, '''
$a11yClasses
Widget f() =>
    Semantics(button: true, excludeSemantics: true, onLongPress: () {});
''');
  }

  Future<void> test_allows_a_button_that_keeps_child_actions() async {
    await expectCleanIn(uiFile, '''
$a11yClasses
Widget f() => Semantics(button: true, child: InkWell(onTap: () {}));
''');
  }

  Future<void> test_allows_excluding_content_that_is_no_button() async {
    await expectCleanIn(uiFile, '''
$a11yClasses
Widget f() => Semantics(button: false, excludeSemantics: true);
Widget g() => Semantics(label: 'Total', excludeSemantics: true);
''');
  }

  Future<void> test_reports_an_excluded_tappable_child() async {
    const body = '''
Widget f() => Semantics(
  label: 'Add',
  excludeSemantics: true,
  child: Padding(child: InkWell(onTap: () {})),
);
''';
    await expectReportsIn(uiFile, a11yClasses, body, ['Semantics']);
  }

  Future<void> test_reports_an_excluded_tappable_local() async {
    const body = '''
Widget f() {
  final face = InkWell(onTap: () {});
  return Semantics(excludeSemantics: true, child: face);
}
''';
    await expectReportsIn(uiFile, a11yClasses, body, ['Semantics']);
  }

  Future<void> test_allows_a_disabled_button_without_a_tap() async {
    await expectCleanIn(uiFile, '''
$a11yClasses
Widget f() =>
    Semantics(button: true, enabled: false, excludeSemantics: true);
''');
  }

  Future<void> test_allows_an_excluded_child_without_a_handler() async {
    await expectCleanIn(uiFile, '''
$a11yClasses
Widget f() => Semantics(excludeSemantics: true, child: InkWell(onTap: null));
''');
  }

  Future<void> test_ignores_test_files() async {
    await expectCleanIn(testFile, '''
$a11yClasses
Widget f() => Semantics(button: true, excludeSemantics: true);
''');
  }
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedInertSemanticsButtonTest);
  });
}
