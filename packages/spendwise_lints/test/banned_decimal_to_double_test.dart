import 'package:spendwise_lints/src/rules/banned_decimal_to_double.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/money_rule_base.dart';

const _chartSeamFile = '/home/test/app/lib/ui/format/chart_value.dart';
const _testFile = '/home/test/test/amount_test.dart';

@reflectiveTest
class BannedDecimalToDoubleTest extends MoneyRuleTest {
  @override
  BannedDecimalToDouble createRule() => BannedDecimalToDouble();

  Future<void> test_reports_decimal_to_double() async {
    const source =
        '''
$moneyImport
double f(Decimal d) => d.toDouble();
''';
    await expectReportOn(source, 'd.toDouble()');
  }

  Future<void> test_reports_rational_to_double() async {
    const source =
        '''
$moneyImport
double f(Decimal a, Decimal b) => (a / b).toDouble();
''';
    await expectReportOn(source, '(a / b).toDouble()');
  }

  Future<void> test_allows_int_to_double() async {
    await assertNoDiagnostics('double f(int i) => i.toDouble();');
  }

  Future<void> test_allows_the_chart_seam() async {
    newFile(_chartSeamFile, '''
$moneyImport
double f(Decimal d) => d.toDouble();
''');
    await assertNoDiagnosticsInFile(_chartSeamFile);
  }

  Future<void> test_reports_in_test_files() async {
    const source =
        '''
$moneyImport
double f(Decimal d) => d.toDouble();
''';
    newFile(_testFile, source);
    await assertDiagnosticsInFile(_testFile, [
      lint(source.indexOf('d.toDouble()'), 'd.toDouble()'.length),
    ]);
  }

  Future<void> test_allows_other_decimal_methods() async {
    await assertNoDiagnostics('''
$moneyImport
Decimal f(Decimal d) => d.round(scale: 0);
''');
  }

  Future<void> test_allows_a_user_defined_decimal() async {
    await assertNoDiagnostics('''
class Decimal {
  double toDouble() => 0;
}

double f(Decimal d) => d.toDouble();
''');
  }

  Future<void> test_ignores_files_outside_lib_and_test() async {
    await expectCleanOutsideCheckedPaths('''
$moneyImport
double f(Decimal d) => d.toDouble();
''');
  }
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedDecimalToDoubleTest);
  });
}
