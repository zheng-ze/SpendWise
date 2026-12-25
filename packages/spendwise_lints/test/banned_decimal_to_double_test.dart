import 'package:spendwise_lints/src/rules/banned_decimal_to_double.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/money_rule_base.dart';

const _chartSeamFile = '/home/pkg/app/lib/ui/format/chart_value.dart';
const _testFile = '/home/pkg/test/amount_test.dart';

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

  Future<void> test_reports_a_tear_off() async {
    const source =
        '''
$moneyImport
Object f(Decimal d) => d.toDouble;
''';
    await expectReportOn(source, 'd.toDouble');
  }

  Future<void> test_reports_an_implicit_call_in_an_extension() async {
    const source =
        '''
$moneyImport
extension on Decimal { double get d => toDouble(); }
''';
    await expectReportOn(source, 'toDouble()');
  }

  Future<void> test_reports_a_type_parameter() async {
    const source =
        '''
$moneyImport
double f<T extends Decimal>(T d) => d.toDouble();
''';
    await expectReportOn(source, 'd.toDouble()');
  }

  Future<void> test_allows_a_local_function_named_to_double() async {
    await assertNoDiagnostics('''
$moneyImport
extension on Decimal { double get d { double toDouble() => 0; return toDouble(); } }
''');
  }

  Future<void> test_reports_a_rational() async {
    const source =
        '''
$rationalImport
double f(Rational r) => r.toDouble();
''';
    await expectReportOn(source, 'r.toDouble()');
  }
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedDecimalToDoubleTest);
  });
}
