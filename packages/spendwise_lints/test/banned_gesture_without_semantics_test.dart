import 'package:analyzer/error/error.dart';
import 'package:spendwise_lints/src/rules/banned_gesture_without_semantics.dart';
import 'package:test/test.dart' show Timeout, anything, expect;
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

  @TestTimeout(Timeout(Duration(seconds: 30)))
  Future<void> test_terminates_on_a_self_referencing_widget_local() async {
    const source =
        '''
$a11yClasses
void f() {
  late final OverlayEntry e = OverlayEntry(
    builder: (_) => GestureDetector(onTap: () => e.remove(), child: Icon(1)),
  );
}
''';
    await expectLintAmongErrorsIn(uiFile, source, 'GestureDetector');
  }

  Future<void> test_reports_every_gesture_class() async {
    const body = '''
Widget f() => GestureDetector(onTap: () {}, child: Icon(1));
Widget g() => InkWell(onTap: () {}, child: Icon(1));
''';
    await expectReportsIn(uiFile, a11yClasses, body, [
      'GestureDetector',
      'InkWell',
    ]);
  }

  @TestTimeout(Timeout(Duration(seconds: 30)))
  Future<void> test_terminates_on_mutually_referencing_locals() async {
    const body = '''
void f() {
  late final Widget b;
  late final Widget a = GestureDetector(onTap: () => show(b), child: Icon(1));
  b = Padding(child: a);
  late final Widget c = Padding(child: d);
  late final Widget d = InkWell(onTap: () {}, child: c);
}
''';
    newFile(uiFile, '$a11yClasses\n$body');
    final resolved = await resolveFile(convertPath(uiFile));
    expect(resolved.diagnostics.where((d) => d.diagnosticCode is LintCode), [
      anything,
      anything,
    ]);
  }

  Future<void> test_reports_text_only_inside_a_callback() async {
    const source =
        '''
$a11yClasses
Widget f() => GestureDetector(onTap: () => show(Text('a')), child: Icon(1));
''';
    await expectReportIn(uiFile, source, 'GestureDetector', last: true);
  }

  Future<void> test_reports_text_only_inside_a_callback_block() async {
    const source =
        '''
$a11yClasses
Widget f() => GestureDetector(
  onTap: () {
    final label = Text('a');
    show(label);
  },
  child: Icon(1),
);
''';
    await expectReportIn(uiFile, source, 'GestureDetector', last: true);
  }

  Future<void> test_allows_text_from_a_builder() async {
    await expectCleanIn(uiFile, '''
$a11yClasses
Widget f() => GestureDetector(
  onTap: () {},
  child: Builder(builder: (_) => Text('Open')),
);
''');
  }

  Future<void> test_reports_a_dot_shorthand_gesture_detector() async {
    const source =
        '''
$a11yClasses
void f() {
  final GestureDetector tap = .new(onTap: () {}, child: Icon(1));
}
''';
    await expectReportIn(uiFile, source, 'new', last: true);
  }

  Future<void> test_allows_a_dot_shorthand_text_descendant() async {
    await expectCleanIn(uiFile, '''
$a11yClasses
void f() {
  final Text label = .new('Open');
  GestureDetector(onTap: () {}, child: label);
}
''');
  }
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedGestureWithoutSemanticsTest);
  });
}
