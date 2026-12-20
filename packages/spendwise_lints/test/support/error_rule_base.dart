import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';

import 'package_root.dart';

const domainFile = '$checkedPackageRoot/packages/domain/lib/src/sample.dart';
const analysisFile = '$checkedPackageRoot/packages/analysis/lib/sample.dart';
const ocrFile = '$checkedPackageRoot/packages/ocr/lib/src/sample.dart';
const appFile = '$checkedPackageRoot/app/lib/ledger/sample.dart';
const uiFile = '$checkedPackageRoot/app/lib/ui/sample.dart';
const testSupportFile =
    '$checkedPackageRoot/packages/test_support/lib/sample.dart';
const generatedFile = '$checkedPackageRoot/app/lib/ledger/sample.g.dart';
const testFile = '$checkedPackageRoot/app/test/sample_test.dart';

const errorStubs = '''
class StateError extends Error {
  StateError(String message);
}

class ArgumentError extends Error {
  ArgumentError(String message);
  ArgumentError.value(Object? value, String name, String message);
}

class UnsupportedError extends Error {
  UnsupportedError(String message);
}

class FormatException implements Exception {
  FormatException(String message);
}

''';

abstract class ErrorRuleTest extends AnalysisRuleTest {
  @override
  String get testPackageRootPath => checkedPackageRoot;

  AnalysisRule createRule();

  @override
  void setUp() {
    rule = createRule();
    super.setUp();
  }

  Future<void> expectReportIn(
    String path,
    String source,
    String snippet,
  ) async {
    newFile(path, '$errorStubs$source');
    await assertDiagnosticsInFile(path, [
      lint(errorStubs.length + source.indexOf(snippet), snippet.length),
    ]);
  }

  Future<void> expectCleanIn(String path, String source) async {
    newFile(path, '$errorStubs$source');
    await assertNoDiagnosticsInFile(path);
  }
}
