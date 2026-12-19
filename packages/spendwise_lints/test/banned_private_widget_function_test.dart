import 'package:spendwise_lints/src/rules/banned_private_widget_function.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/widget_rule_base.dart';

@reflectiveTest
class BannedPrivateWidgetFunctionTest extends WidgetRuleTest {
  @override
  BannedPrivateWidgetFunction createRule() => BannedPrivateWidgetFunction();

  Future<void> test_reports_a_private_top_level_function() async {
    const source =
        '''
$widgetClasses
Widget _tab() => Widget();
''';
    await expectReportIn(uiFile, source, '_tab');
  }

  Future<void> test_reports_a_private_method() async {
    const source =
        '''
$widgetClasses
class Screen {
  Widget _buildBody() => Widget();
}
''';
    await expectReportIn(uiFile, source, '_buildBody');
  }

  Future<void> test_reports_a_private_getter() async {
    const source =
        '''
$widgetClasses
class Screen {
  Widget get _body => Widget();
}
''';
    await expectReportIn(uiFile, source, '_body');
  }

  Future<void> test_reports_a_private_function_returning_a_subclass() async {
    const source =
        '''
$widgetClasses
Text _label() => Text();
''';
    await expectReportIn(uiFile, source, '_label');
  }

  Future<void> test_allows_a_public_function_returning_a_widget() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
Widget tab() => Widget();
''');
  }

  Future<void> test_allows_a_private_function_returning_another_type() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
int _count() => 1;
''');
  }

  Future<void> test_allows_a_local_function() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
Widget build() {
  Widget _row() => Widget();
  return _row();
}
''');
  }

  Future<void> test_reports_in_tests() async {
    const source =
        '''
$widgetClasses
Widget _tab() => Widget();
''';
    await expectReportIn(testFile, source, '_tab');
  }

  Future<void> test_ignores_generated_files() async {
    await expectCleanIn(generatedFile, '''
$widgetClasses
Widget _tab() => Widget();
''');
  }
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedPrivateWidgetFunctionTest);
  });
}
