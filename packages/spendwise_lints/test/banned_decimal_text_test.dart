import 'package:spendwise_lints/src/rules/banned_decimal_text.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/money_rule_base.dart';

const _formatSeamFile = '/home/test/app/lib/ui/format/money_format.dart';
const _mappersSeamFile = '/home/test/app/lib/persistence/mappers/mappers.dart';
const _decimalTextSeamFile =
    '/home/test/packages/domain/lib/src/accounting/decimal_text.dart';

@reflectiveTest
class BannedDecimalTextTest extends MoneyRuleTest {
  @override
  BannedDecimalText createRule() => BannedDecimalText();

  Future<void> test_reports_to_string() async {
    const source =
        '''
$moneyImport
String f(Decimal d) => d.toString();
''';
    await expectReportOn(source, 'd.toString()');
  }

  Future<void> test_reports_interpolation() async {
    const source = r'''
import 'package:decimal/decimal.dart';
String f(Decimal d) => 'total $d';
''';
    await expectReportOn(source, r'$d');
  }

  Future<void> test_allows_interpolating_other_types() async {
    await assertNoDiagnostics(r'''
String f(int i, String s) => '$i ${s.toString()}';
''');
  }

  Future<void> test_allows_the_format_seam() async {
    newFile(_formatSeamFile, '''
$moneyImport
String f(Decimal d) => d.toString();
''');
    await assertNoDiagnosticsInFile(_formatSeamFile);
  }

  Future<void> test_allows_the_mappers_seam() async {
    newFile(_mappersSeamFile, '''
$moneyImport
String f(Decimal d) => d.toString();
''');
    await assertNoDiagnosticsInFile(_mappersSeamFile);
  }

  Future<void> test_allows_the_decimal_text_seam() async {
    newFile(_decimalTextSeamFile, '''
$moneyImport
String f(Decimal d) => d.toString();
''');
    await assertNoDiagnosticsInFile(_decimalTextSeamFile);
  }

  Future<void> test_allows_other_decimal_methods() async {
    await assertNoDiagnostics('''
$moneyImport
Decimal f(Decimal d) => d.round(scale: 0);
''');
  }

  Future<void> test_ignores_files_outside_lib_and_test() async {
    await expectCleanOutsideCheckedPaths('''
$moneyImport
String f(Decimal d) => d.toString();
''');
  }
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedDecimalTextTest);
  });
}
