import 'package:spendwise_lints/src/rules/banned_unscaled_decimal_rounding.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/money_rule_base.dart';
import 'support/package_root.dart';

@reflectiveTest
class BannedUnscaledDecimalRoundingTest extends MoneyRuleTest {
  @override
  BannedUnscaledDecimalRounding createRule() => BannedUnscaledDecimalRounding();

  Future<void> test_reports_unscaled_round() async {
    const source =
        '''
$moneyImport
Decimal f(Decimal d) => d.round();
''';
    await expectReportOn(source, 'd.round()');
  }

  Future<void> test_reports_unscaled_floor_ceil_truncate() async {
    const source =
        '''
$moneyImport
void f(Decimal d) {
  d.floor();
  d.ceil();
  d.truncate();
}
''';
    await assertDiagnostics(source, [
      lint(source.indexOf('d.floor()'), 'd.floor()'.length),
      lint(source.indexOf('d.ceil()'), 'd.ceil()'.length),
      lint(source.indexOf('d.truncate()'), 'd.truncate()'.length),
    ]);
  }

  Future<void> test_reports_rational_rounding() async {
    const source =
        '''
$moneyImport
Object f(Decimal a, Decimal b) => (a / b).round();
''';
    await expectReportOn(source, '(a / b).round()');
  }

  Future<void> test_reports_to_big_int_to_int() async {
    const source =
        '''
$moneyImport
int f(Decimal d) => d.toBigInt().toInt();
''';
    await expectReportOn(source, 'd.toBigInt().toInt()');
  }

  Future<void> test_allows_scaled_rounding() async {
    await assertNoDiagnostics('''
$moneyImport
void f(Decimal d) {
  d.round(scale: 2);
  d.floor(scale: 2);
}
''');
  }

  Future<void> test_allows_rounding_other_types() async {
    await assertNoDiagnostics('''
class Plain {
  int round() => 0;
  int toInt() => 0;
}

int f(Plain p) => p.round() + p.toInt();
''');
  }

  Future<void> test_allows_big_int_to_string() async {
    await assertNoDiagnostics('''
$moneyImport
String f(Decimal d) => d.toBigInt().toString();
''');
  }

  Future<void> test_allows_to_int_on_a_non_big_int_conversion() async {
    await assertNoDiagnostics('''
$moneyImport
extension on Decimal {
  int toInt() => 0;
}

int f(Decimal d) => d.floor(scale: 2).toInt();
''');
  }

  Future<void> test_allows_to_int_on_a_big_int_from_another_type() async {
    await assertNoDiagnostics('''
$moneyImport
abstract class Plain {
  BigInt toBigInt();
}

int f(Plain p) => p.toBigInt().toInt();
''');
  }

  Future<void> test_ignores_files_outside_lib_and_test() async {
    await expectCleanOutsideCheckedPaths('''
$moneyImport
Decimal f(Decimal d) => d.round();
''');
  }

  Future<void> test_allows_bare_rounding_in_the_whole_unit_seam() async {
    const path =
        '$checkedPackageRoot/packages/domain/lib/src/accounting/decimal_math.dart';
    newFile(path, '''
$moneyImport
Decimal f(Decimal d) => d.round();
''');
    await assertNoDiagnosticsInFile(path);
  }
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedUnscaledDecimalRoundingTest);
  });
}
