import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';

import 'package_root.dart';

const moneyImport = "import 'package:decimal/decimal.dart';";
const rationalImport = "import 'package:rational/rational.dart';";
const uncheckedPathFile = '$checkedPackageRoot/bin/unchecked.dart';

const _rationalSource = '''
class Rational {
  double toDouble() => 0;
  Rational round() => this;
  Rational floor() => this;
  Rational ceil() => this;
  Rational truncate() => this;
}
''';

const _decimalSource = '''
import 'package:rational/rational.dart';

class Decimal {
  Decimal operator +(Decimal other) => this;
  Decimal operator *(Decimal other) => this;
  Decimal operator %(Decimal other) => this;
  Rational operator /(Decimal other) => Rational();
  BigInt operator ~/(Decimal other) => BigInt.zero;
  double toDouble() => 0;
  BigInt toBigInt() => BigInt.zero;
  Decimal round({int scale = 0}) => this;
  Decimal floor({int scale = 0}) => this;
  Decimal ceil({int scale = 0}) => this;
  Decimal truncate({int scale = 0}) => this;
}

extension BigIntToInt on BigInt {
  int toInt() => 0;
}

extension RationalExt on Rational {
  Decimal toDecimal({int Function(int)? scaleOnInfinitePrecision}) => Decimal();
}
''';

abstract class MoneyRuleTest extends AnalysisRuleTest {
  @override
  String get testPackageRootPath => checkedPackageRoot;

  AnalysisRule createRule();

  @override
  void setUp() {
    rule = createRule();
    newPackage('rational').addFile('lib/rational.dart', _rationalSource);
    newPackage('decimal').addFile('lib/decimal.dart', _decimalSource);
    super.setUp();
  }

  Future<void> expectCleanOutsideCheckedPaths(String source) async {
    newFile(uncheckedPathFile, source);
    await assertNoDiagnosticsInFile(uncheckedPathFile);
  }

  Future<void> expectReportOn(String source, String snippet) =>
      assertDiagnostics(source, [
        lint(source.indexOf(snippet), snippet.length),
      ]);
}
