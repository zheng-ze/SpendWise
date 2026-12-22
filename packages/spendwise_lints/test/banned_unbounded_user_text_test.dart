import 'package:spendwise_lints/src/rules/banned_unbounded_user_text.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/a11y_rule_base.dart';
import 'support/widget_rule_base.dart';

const _domainSource = '''
class Account {
  String name = '';
  String? note;
  int count = 0;
}
''';

const _appSource = '''
class Detail {
  String text = '';
}
class NameRow {
  Detail note = Detail();
  String name = '';
  String title = '';
}
''';

const _domainImport = "import 'package:domain/domain.dart';";
const _appImport = "import 'package:spendwise/rows.dart';";

@reflectiveTest
class BannedUnboundedUserTextTest extends WidgetRuleTest {
  @override
  BannedUnboundedUserText createRule() => BannedUnboundedUserText();

  @override
  void setUp() {
    newPackage('domain').addFile('lib/domain.dart', _domainSource);
    newPackage('spendwise').addFile('lib/rows.dart', _appSource);
    super.setUp();
  }

  Future<void> test_reports_a_domain_name() async {
    const source =
        '''
$_domainImport
$a11yClasses
Widget f(Account a) => Text(a.name);
''';
    await expectReportIn(uiFile, source, 'Text', last: true);
  }

  Future<void> test_reports_an_app_row_name() async {
    const source =
        '''
$_appImport
$a11yClasses
Widget f(NameRow r) => Text(r.name);
''';
    await expectReportIn(uiFile, source, 'Text', last: true);
  }

  Future<void> test_allows_a_note_that_is_not_a_string() async {
    await expectCleanIn(uiFile, '''
$_appImport
$a11yClasses
Widget f(NameRow r) => Text(r.note.text);
''');
  }

  Future<void> test_allows_an_app_row_title() async {
    await expectCleanIn(uiFile, '''
$_appImport
$a11yClasses
Widget f(NameRow r) => Text(r.title);
''');
  }

  Future<void> test_allows_a_parameter_named_name() async {
    await expectCleanIn(uiFile, '''
$a11yClasses
Widget f(String name) => Text(name);
''');
  }

  Future<void> test_reports_an_interpolated_name() async {
    const source =
        '''
$_domainImport
$a11yClasses
Widget f(Account a) => Text('Paid ${r'$'}{a.name}');
''';
    await expectReportIn(uiFile, source, 'Text', last: true);
  }

  Future<void> test_reports_a_nullable_note_with_a_fallback() async {
    const source =
        '''
$_domainImport
$a11yClasses
Widget f(Account a) => Text(a.note ?? '');
''';
    await expectReportIn(uiFile, source, 'Text', last: true);
  }

  Future<void> test_reports_a_name_read_through_a_call() async {
    const source =
        '''
$_domainImport
$a11yClasses
Account load() => Account();
Widget f() => Text(load().name);
''';
    await expectReportIn(uiFile, source, 'Text', last: true);
  }

  Future<void> test_reports_a_text_with_only_max_lines() async {
    const source =
        '''
$_domainImport
$a11yClasses
Widget f(Account a) => Text(a.name, maxLines: 1);
''';
    await expectReportIn(uiFile, source, 'Text', last: true);
  }

  Future<void> test_reports_a_text_with_only_overflow() async {
    const source =
        '''
$_domainImport
$a11yClasses
Widget f(Account a) => Text(a.name, overflow: 1);
''';
    await expectReportIn(uiFile, source, 'Text', last: true);
  }

  Future<void> test_allows_a_bounded_text() async {
    await expectCleanIn(uiFile, '''
$_domainImport
$a11yClasses
Widget f(Account a) => Text(a.name, maxLines: 1, overflow: 1);
''');
  }

  Future<void> test_allows_a_domain_field_that_is_not_user_text() async {
    await expectCleanIn(uiFile, '''
$_domainImport
$a11yClasses
Widget f(Account a) => Text('${r'$'}{a.count}');
''');
  }

  Future<void> test_allows_a_name_on_a_local_type() async {
    await expectCleanIn(uiFile, '''
$a11yClasses
class Local {
  String name = '';
}
Widget f(Local l) => Text(l.name);
''');
  }

  Future<void> test_allows_a_literal() async {
    await expectCleanIn(uiFile, '''
$a11yClasses
Widget f() => Text('Name');
''');
  }

  Future<void> test_ignores_test_files() async {
    await expectCleanIn(testFile, '''
$_domainImport
$a11yClasses
Widget f(Account a) => Text(a.name);
''');
  }
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedUnboundedUserTextTest);
  });
}
