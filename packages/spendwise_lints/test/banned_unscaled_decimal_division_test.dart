import 'package:spendwise_lints/src/rules/banned_unscaled_decimal_division.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/money_rule_base.dart';

@reflectiveTest
class BannedUnscaledDecimalDivisionTest extends MoneyRuleTest {
  @override
  BannedUnscaledDecimalDivision createRule() => BannedUnscaledDecimalDivision();

  Future<void> test_reports_bare_division() async {
    const source =
        '''
$moneyImport
Object f(Decimal a, Decimal b) => a / b;
''';
    await expectReportOn(source, 'a / b');
  }

  Future<void> test_reports_division_scaled_by_another_method() async {
    const source =
        '''
$moneyImport
Object f(Decimal a, Decimal b) => (a / b).toString();
''';
    await expectReportOn(source, 'a / b');
  }

  Future<void> test_allows_scaled_division() async {
    await assertNoDiagnostics('''
$moneyImport
Decimal f(Decimal a, Decimal b) =>
    (a / b).toDecimal(scaleOnInfinitePrecision: (_) => 2);
''');
  }

  Future<void> test_allows_unparenthesised_scaled_division() async {
    await assertNoDiagnostics('''
$moneyImport
Decimal f(Decimal a, Decimal b, Decimal c) =>
    (a * b / c).toDecimal(scaleOnInfinitePrecision: (_) => 2);
''');
  }

  Future<void> test_allows_division_of_other_types() async {
    await assertNoDiagnostics('double f(int a, double b) => a / b;');
  }

  Future<void> test_allows_other_decimal_operators() async {
    await assertNoDiagnostics('''
$moneyImport
Decimal f(Decimal a, Decimal b) => a + b;
''');
  }

  Future<void> test_reports_division_converted_without_a_scale() async {
    const source =
        '''
$moneyImport
Decimal f(Decimal a, Decimal b) => (a / b).toDecimal();
''';
    await expectReportOn(source, 'a / b');
  }

  Future<void> test_reports_a_scale_argument_on_another_method() async {
    const source =
        '''
$moneyImport
$rationalImport
extension on Rational {
  Decimal other({int Function(int)? scaleOnInfinitePrecision}) => Decimal();
}

Decimal f(Decimal a, Decimal b) =>
    (a / b).other(scaleOnInfinitePrecision: (_) => 2);
''';
    await expectReportOn(source, 'a / b');
  }

  Future<void> test_ignores_files_outside_lib_and_test() async {
    await expectCleanOutsideCheckedPaths('''
$moneyImport
Object f(Decimal a, Decimal b) => a / b;
''');
  }
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedUnscaledDecimalDivisionTest);
  });
}
