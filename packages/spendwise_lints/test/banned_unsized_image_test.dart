import 'package:spendwise_lints/src/rules/banned_unsized_image.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/widget_rule_base.dart';

@reflectiveTest
class BannedUnsizedImageTest extends WidgetRuleTest {
  @override
  BannedUnsizedImage createRule() => BannedUnsizedImage();

  Future<void> test_allows_a_plain_image() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
Widget f() => Image(image: 1);
''');
  }

  Future<void> test_allows_an_asset_without_a_cache_size() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
Widget f() => Image.asset('a');
''');
  }

  Future<void> test_reports_a_file_image_without_a_cache_size() async {
    const source =
        '''
$widgetClasses
Widget f() => Image.file('f');
''';
    await expectReportIn(uiFile, source, 'Image.file', last: true);
  }

  Future<void> test_reports_a_memory_image_without_a_cache_size() async {
    const source =
        '''
$widgetClasses
Widget f() => Image.memory('m');
''';
    await expectReportIn(uiFile, source, 'Image.memory', last: true);
  }

  Future<void> test_reports_a_network_image_without_a_cache_size() async {
    const source =
        '''
$widgetClasses
Widget f() => Image.network('u', errorBuilder: 1);
''';
    await expectReportIn(uiFile, source, 'Image.network', last: true);
  }

  Future<void> test_reports_a_network_image_without_error_builder() async {
    const source =
        '''
$widgetClasses
Widget f() => Image.network('u', cacheWidth: 100);
''';
    await expectReportIn(uiFile, source, 'Image.network', last: true);
  }

  Future<void> test_allows_an_asset_with_a_cache_width() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
Widget f() => Image.asset('a', cacheWidth: 100);
''');
  }

  Future<void> test_allows_an_asset_with_a_cache_height() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
Widget f() => Image.asset('a', cacheHeight: 100);
''');
  }

  Future<void> test_allows_a_complete_network_image() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
Widget f() => Image.network('u', cacheWidth: 100, errorBuilder: 1);
''');
  }

  Future<void> test_ignores_other_widgets() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
Widget f() => Text();
''');
  }

  Future<void> test_allows_test_files() async {
    await expectCleanIn(testFile, '''
$widgetClasses
Widget f() => Image(image: 1);
''');
  }

  Future<void> test_allows_a_sized_file_image() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
Widget f() => Image.file('f', cacheWidth: 100);
''');
  }

  Future<void> test_allows_a_sized_memory_image() async {
    await expectCleanIn(uiFile, '''
$widgetClasses
Widget f() => Image.memory('m', cacheWidth: 100);
''');
  }

  Future<void> test_reports_a_dot_shorthand_network_image() async {
    const source =
        '''
$widgetClasses
void f() {
  final Image image = .network('u');
}
''';
    await expectReportIn(uiFile, source, 'network', last: true);
  }

  Future<void> test_ignores_an_unsized_file_image_in_test_files() async {
    await expectCleanIn(testFile, '''
$widgetClasses
Widget f() => Image.file('f');
''');
  }

  Future<void> test_ignores_an_unsized_image_in_generated_files() async {
    await expectCleanIn(generatedFile, '''
$widgetClasses
Widget f() => Image.file('f');
''');
  }
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedUnsizedImageTest);
  });
}
