import 'package:spendwise_lints/src/rules/banned_intl_format.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/a11y_rule_base.dart';
import 'support/widget_rule_base.dart';

const _intlSource = '''
class DateFormat {
  DateFormat(String? pattern, [String? locale]);
  DateFormat.yMd([String? locale]);
}
class NumberFormat {
  NumberFormat(String? pattern, [String? locale]);
  NumberFormat.percentPattern([String? locale]);
  NumberFormat.currency({String? locale, String? symbol});
}
''';

const _imports = "import 'package:intl/intl.dart';";

@reflectiveTest
class BannedIntlFormatTest extends WidgetRuleTest {
  @override
  BannedIntlFormat createRule() => BannedIntlFormat();

  @override
  void setUp() {
    newPackage('intl').addFile('lib/intl.dart', _intlSource);
    super.setUp();
  }

  Future<void> test_reports_a_date_format_outside_the_seam() async {
    const source =
        '''
$_imports
final f = DateFormat('yMd', 'en_US');
''';
    await expectReportIn(uiFile, source, 'DateFormat');
  }

  Future<void> test_reports_a_number_format_outside_the_seam() async {
    const source =
        '''
$_imports
final f = NumberFormat.percentPattern('en_US');
''';
    await expectReportIn(nonUiAppFile, source, 'NumberFormat.percentPattern');
  }

  Future<void> test_reports_a_date_format_without_a_locale() async {
    const source =
        '''
$_imports
final f = DateFormat('yMd');
''';
    await expectReportIn(formatFile, source, 'DateFormat');
  }

  Future<void> test_reports_a_named_date_format_without_a_locale() async {
    const source =
        '''
$_imports
final f = DateFormat.yMd();
''';
    await expectReportIn(formatFile, source, 'DateFormat.yMd');
  }

  Future<void> test_reports_a_named_number_format_without_a_locale() async {
    const source =
        '''
$_imports
final f = NumberFormat.currency(symbol: 'S');
''';
    await expectReportIn(formatFile, source, 'NumberFormat.currency');
  }

  Future<void> test_reports_a_null_locale() async {
    const source =
        '''
$_imports
final f = NumberFormat.currency(locale: null);
''';
    await expectReportIn(formatFile, source, 'NumberFormat.currency');
  }

  Future<void> test_allows_a_positional_locale_in_the_seam() async {
    await expectCleanIn(formatFile, '''
$_imports
final f = DateFormat('yMd', 'en_US');
final g = NumberFormat('#', 'en_US');
''');
  }

  Future<void> test_allows_a_named_constructor_locale_in_the_seam() async {
    await expectCleanIn(formatFile, '''
$_imports
final f = DateFormat.yMd('en_US');
final g = NumberFormat.percentPattern('en_US');
''');
  }

  Future<void> test_allows_a_locale_argument_in_the_seam() async {
    await expectCleanIn(formatFile, '''
$_imports
final f = NumberFormat.currency(locale: 'en_US');
''');
  }

  Future<void> test_ignores_other_classes() async {
    await expectCleanIn(uiFile, '''
class Other {}
final f = Other();
''');
  }

  Future<void> test_ignores_test_files() async {
    await expectCleanIn(testFile, '''
$_imports
final f = DateFormat('yMd');
''');
  }

  Future<void> test_ignores_generated_files_in_the_app() async {
    await expectCleanIn(generatedFile, '''
$_imports
final f = DateFormat('yMd');
''');
  }

  Future<void> test_ignores_files_outside_the_app() async {
    await expectCleanIn(outsideFile, '''
$_imports
final f = DateFormat('yMd');
''');
  }

  Future<void> test_reports_a_dot_shorthand_date_format() async {
    const source =
        '''
$_imports
final DateFormat f = .yMd();
''';
    await expectReportIn(formatFile, source, 'yMd');
  }

  Future<void> test_reports_a_dot_shorthand_outside_the_seam() async {
    const source =
        '''
$_imports
final NumberFormat f = .new('#', 'en_US');
''';
    await expectReportIn(uiFile, source, 'new');
  }

  Future<void> test_allows_dot_shorthands_with_a_locale_in_the_seam() async {
    await expectCleanIn(formatFile, '''
$_imports
final DateFormat f = .new('yMd', 'en_US');
final DateFormat g = .yMd('en_US');
''');
  }
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedIntlFormatTest);
  });
}
