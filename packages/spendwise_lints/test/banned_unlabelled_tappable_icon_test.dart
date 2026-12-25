import 'package:spendwise_lints/src/rules/banned_unlabelled_tappable_icon.dart';
import 'package:test/test.dart' show Timeout;
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/a11y_rule_base.dart';
import 'support/widget_rule_base.dart';

@reflectiveTest
class BannedUnlabelledTappableIconTest extends WidgetRuleTest {
  @override
  BannedUnlabelledTappableIcon createRule() => BannedUnlabelledTappableIcon();

  Future<void> test_reports_an_icon_in_a_gesture_detector() async {
    const source =
        '''
$a11yClasses
Widget f() => GestureDetector(onTap: () {}, child: Icon(1));
''';
    await expectReportIn(uiFile, source, 'Icon', last: true);
  }

  Future<void> test_reports_an_icon_in_an_ink_well() async {
    const source =
        '''
$a11yClasses
Widget f() => InkWell(onTap: () {}, child: Padding(child: Icon(1)));
''';
    await expectReportIn(uiFile, source, 'Icon', last: true);
  }

  Future<void> test_reports_an_image_in_an_ink_response() async {
    const source =
        '''
$a11yClasses
Widget f() => InkResponse(onTap: () {}, child: Image.asset('a'));
''';
    await expectReportIn(uiFile, source, 'Image.asset', last: true);
  }

  Future<void> test_reports_an_icon_in_a_button_with_a_null_tooltip() async {
    const source =
        '''
$a11yClasses
Widget f() => IconButton(onPressed: () {}, tooltip: null, icon: Icon(1));
''';
    await expectReportIn(uiFile, source, 'Icon', last: true);
  }

  Future<void> test_reports_an_icon_in_a_long_press_target() async {
    const source =
        '''
$a11yClasses
Widget f() => GestureDetector(onLongPress: () {}, child: Icon(1));
''';
    await expectReportIn(uiFile, source, 'Icon', last: true);
  }

  Future<void> test_reports_an_icon_held_in_a_local() async {
    const source =
        '''
$a11yClasses
Widget f() {
  final icon = Icon(1);
  return GestureDetector(onTap: () {}, child: icon);
}
''';
    await expectReportIn(uiFile, source, 'Icon', last: true);
  }

  Future<void> test_allows_a_semantic_label() async {
    await expectCleanIn(uiFile, '''
$a11yClasses
Widget f() => GestureDetector(
  onTap: () {},
  child: Icon(1, semanticLabel: 'Open'),
);
''');
  }

  Future<void> test_reports_a_null_semantic_label() async {
    const source =
        '''
$a11yClasses
Widget f() => GestureDetector(onTap: () {}, child: Icon(1, semanticLabel: null));
''';
    await expectReportIn(uiFile, source, 'Icon', last: true);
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

  Future<void> test_allows_a_tooltip_ancestor() async {
    await expectCleanIn(uiFile, '''
$a11yClasses
Widget f() => Tooltip(
  message: 'Open',
  child: GestureDetector(onTap: () {}, child: Icon(1)),
);
''');
  }

  Future<void> test_allows_an_icon_button_with_a_tooltip() async {
    await expectCleanIn(uiFile, '''
$a11yClasses
Widget f() => IconButton(onPressed: () {}, tooltip: 'Open', icon: Icon(1));
''');
  }

  Future<void> test_allows_a_text_label_in_the_tap_target() async {
    await expectCleanIn(uiFile, '''
$a11yClasses
Widget f() => InkWell(
  onTap: () {},
  child: Row(children: [Icon(1), Text('Open')]),
);
''');
  }

  Future<void> test_allows_a_text_button_with_a_label() async {
    await expectCleanIn(uiFile, '''
$a11yClasses
Widget f() => TextButton(onPressed: () {}, child: Row(children: [Icon(1), Text('Open')]));
''');
  }

  Future<void> test_allows_an_icon_that_is_not_tappable() async {
    await expectCleanIn(uiFile, '''
$a11yClasses
Widget f() => Row(children: [Icon(1)]);
''');
  }

  Future<void> test_allows_an_icon_in_a_target_without_a_tap_handler() async {
    await expectCleanIn(uiFile, '''
$a11yClasses
Widget f() => GestureDetector(child: Icon(1));
''');
  }

  Future<void> test_allows_an_icon_in_a_target_with_a_null_tap_handler() async {
    await expectCleanIn(uiFile, '''
$a11yClasses
Widget f() => GestureDetector(onTap: null, child: Icon(1));
''');
  }

  Future<void> test_ignores_other_widgets_in_a_tap_target() async {
    await expectCleanIn(uiFile, '''
$a11yClasses
Widget f() => GestureDetector(onTap: () {}, child: Padding());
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
    await expectLintAmongErrorsIn(uiFile, source, 'Icon');
  }

  Future<void> test_reports_every_tap_target() async {
    const names = [
      'GestureDetector(onTap',
      'InkWell(onTap',
      'InkResponse(onTap',
      'IconButton(onPressed',
      'TextButton(onPressed',
      'ElevatedButton(onPressed',
      'OutlinedButton(onPressed',
      'FilledButton(onPressed',
      'GestureDetector(onDoubleTap',
      'GestureDetector(onLongPress',
    ];
    final body = [
      for (final (i, name) in names.indexed)
        'Widget f$i() => $name: () {}, ${name.startsWith('IconButton') ? 'icon' : 'child'}: Icon(1));',
    ].join('\n');
    final snippets = List.filled(names.length, 'Icon');
    await expectReportsIn(uiFile, a11yClasses, body, snippets);
  }

  Future<void> test_reports_an_icon_beside_text_in_a_callback() async {
    const source =
        '''
$a11yClasses
Widget f() => InkWell(onTap: () => show(Text('Open')), child: Icon(1));
''';
    await expectReportIn(uiFile, source, 'Icon', last: true);
  }

  Future<void> test_allows_text_from_a_builder_in_the_tap_target() async {
    await expectCleanIn(uiFile, '''
$a11yClasses
Widget f() => InkWell(
  onTap: () {},
  child: Row(children: [Icon(1), Builder(builder: (_) => Text('Open'))]),
);
''');
  }

  Future<void> test_reports_a_dot_shorthand_icon() async {
    const source =
        '''
$a11yClasses
Widget f() {
  final Icon icon = .new(1);
  return GestureDetector(onTap: () {}, child: icon);
}
''';
    await expectReportIn(uiFile, source, 'new', last: true);
  }
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedUnlabelledTappableIconTest);
  });
}
