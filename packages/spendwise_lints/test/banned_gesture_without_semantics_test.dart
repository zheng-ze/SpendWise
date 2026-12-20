import 'package:spendwise_lints/src/rules/banned_gesture_without_semantics.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/a11y_rule_base.dart';
import 'support/widget_rule_base.dart';

@reflectiveTest
class BannedGestureWithoutSemanticsTest extends WidgetRuleTest {
  @override
  BannedGestureWithoutSemantics createRule() => BannedGestureWithoutSemantics();

  Future<void> test_reports_a_gesture_detector_around_an_icon() async {
    const source =
        '''
$a11yClasses
Widget f() => GestureDetector(onTap: () {}, child: Icon(1));
''';
    await expectReportIn(uiFile, source, 'GestureDetector', last: true);
  }

  Future<void> test_reports_an_ink_well_around_an_icon() async {
    const source =
        '''
$a11yClasses
Widget f() => InkWell(onTap: () {}, child: Icon(1));
''';
    await expectReportIn(uiFile, source, 'InkWell', last: true);
  }

  Future<void>
  test_reports_a_gesture_detector_in_an_unrelated_semantics() async {
    const source =
        '''
$a11yClasses
Widget f() => Row(children: [
  Semantics(child: Icon(2)),
  GestureDetector(onTap: () {}, child: Icon(1)),
]);
''';
    await expectReportIn(uiFile, source, 'GestureDetector', last: true);
  }

  Future<void> test_allows_a_semantics_ancestor() async {
    await expectCleanIn(uiFile, '''
$a11yClasses
Widget f() => Semantics(
  label: 'Open',
  child: GestureDetector(onTap: () {}, child: Icon(1)),
);
''');
  }

  Future<void> test_allows_a_semantics_ancestor_through_a_local() async {
    await expectCleanIn(uiFile, '''
$a11yClasses
Widget f() {
  final tap = GestureDetector(onTap: () {}, child: Icon(1));
  return Semantics(child: tap);
}
''');
  }

  Future<void> test_allows_a_semantics_descendant() async {
    await expectCleanIn(uiFile, '''
$a11yClasses
Widget f() => InkWell(onTap: () {}, child: Semantics(child: Icon(1)));
''');
  }

  Future<void> test_allows_a_text_descendant() async {
    await expectCleanIn(uiFile, '''
$a11yClasses
Widget f() => InkWell(onTap: () {}, child: Row(children: [Icon(1), Text('Open')]));
''');
  }

  Future<void> test_allows_a_rich_text_descendant() async {
    await expectCleanIn(uiFile, '''
$a11yClasses
Widget f() => GestureDetector(onTap: () {}, child: Text.rich(1));
''');
  }

  Future<void> test_allows_a_text_descendant_through_a_local() async {
    await expectCleanIn(uiFile, '''
$a11yClasses
Widget f() {
  final label = Text('Open');
  return GestureDetector(onTap: () {}, child: label);
}
''');
  }

  Future<void> test_allows_text_held_in_a_local_outside_a_closure() async {
    await expectCleanIn(uiFile, '''
$a11yClasses
Widget f() {
  final label = Text('Open');
  Widget build() {
    return GestureDetector(onTap: () {}, child: Padding(child: label));
  }
  return build();
}
''');
  }

  Future<void> test_reports_a_local_that_holds_no_text() async {
    const source =
        '''
$a11yClasses
Widget f() {
  final icon = Icon(1);
  return GestureDetector(onTap: () {}, child: Padding(child: icon));
}
''';
    await expectReportIn(uiFile, source, 'GestureDetector', last: true);
  }

  Future<void> test_ignores_other_widgets() async {
    await expectCleanIn(uiFile, '''
$a11yClasses
Widget f() => InkResponse(onTap: () {}, child: Icon(1));
''');
  }

  Future<void> test_ignores_test_files() async {
    await expectCleanIn(testFile, '''
$a11yClasses
Widget f() => GestureDetector(onTap: () {}, child: Icon(1));
''');
  }
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedGestureWithoutSemanticsTest);
  });
}
