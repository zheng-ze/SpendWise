import 'package:spendwise_lints/src/rules/banned_money_operators.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/money_rule_base.dart';

@reflectiveTest
class BannedMoneyOperatorsTest extends MoneyRuleTest {
  @override
  BannedMoneyOperators createRule() => BannedMoneyOperators();

  Future<void> test_reports_double_equality() async {
    await expectReportOn('bool f(double a, double b) => a == b;', 'a == b');
  }

  Future<void> test_reports_double_inequality() async {
    await expectReportOn('bool f(double a, double b) => a != b;', 'a != b');
  }

  Future<void> test_allows_null_check_on_nullable_double() async {
    await assertNoDiagnostics('''
bool f(double? a) => a != null;
''');
  }

  Future<void> test_reports_bit_shifts() async {
    const source = '''
void f(int a) {
  a << 1;
  a >> 1;
  a >>> 1;
}
''';
    await assertDiagnostics(source, [
      lint(source.indexOf('a << 1'), 'a << 1'.length),
      lint(source.indexOf('a >> 1'), 'a >> 1'.length),
      lint(source.indexOf('a >>> 1'), 'a >>> 1'.length),
    ]);
  }

  Future<void> test_reports_decimal_modulo() async {
    const source =
        '''
$moneyImport
Decimal f(Decimal a, Decimal b) => a % b;
''';
    await expectReportOn(source, 'a % b');
  }

  Future<void> test_reports_decimal_truncating_division() async {
    const source =
        '''
$moneyImport
BigInt f(Decimal a, Decimal b) => a ~/ b;
''';
    await expectReportOn(source, 'a ~/ b');
  }

  Future<void> test_allows_int_equality_and_modulo() async {
    await assertNoDiagnostics('''
bool f(int a, int b) => a == b || a % b == 0 || a ~/ b == 1;
''');
  }

  Future<void> test_allows_decimal_comparison() async {
    await assertNoDiagnostics('''
$moneyImport
bool f(Decimal a, Decimal b) => a == b;
''');
  }

  Future<void> test_allows_null_on_the_left() async {
    await assertNoDiagnostics('''
bool f(double? a) => null != a;
''');
  }

  Future<void> test_ignores_files_outside_lib_and_test() async {
    await expectCleanOutsideCheckedPaths(
      'bool f(double a, double b) => a == b;',
    );
  }

  Future<void> test_reports_int_compared_with_double() async {
    const source = '''

bool f(int a, double b) => a == b;
''';
    await expectReportOn(source, 'a == b');
  }

  Future<void> test_reports_compound_decimal_modulo() async {
    const source =
        '''
$moneyImport
void f(Decimal x, Decimal b) { x %= b; }
''';
    await expectReportOn(source, 'x %= b');
  }

  Future<void> test_reports_compound_shift_left() async {
    const source = '''

void f(int x) { x <<= 2; }
''';
    await expectReportOn(source, 'x <<= 2');
  }

  Future<void> test_reports_compound_shift_right() async {
    const source = '''

void f(int x) { x >>= 2; }
''';
    await expectReportOn(source, 'x >>= 2');
  }

  Future<void> test_reports_compound_shift_unsigned_right() async {
    const source = '''

void f(int x) { x >>>= 2; }
''';
    await expectReportOn(source, 'x >>>= 2');
  }

  Future<void> test_allows_compound_modulo_on_an_int() async {
    await assertNoDiagnostics('''
void f(int x) { x %= 2; x ~/= 2; x += 1; }
''');
  }
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedMoneyOperatorsTest);
  });
}
