import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';

import 'package_root.dart';

const domainFile = '$checkedPackageRoot/packages/domain/lib/src/sample.dart';
const mappersFile =
    '$checkedPackageRoot/app/lib/persistence/mappers/sample.dart';
const storeFile = '$checkedPackageRoot/app/lib/persistence/store/sample.dart';
const settingsFile = '$checkedPackageRoot/app/lib/settings/sample.dart';
const uiFile = '$checkedPackageRoot/app/lib/ui/sample.dart';
const generatedFile = '$checkedPackageRoot/app/lib/persistence/sample.g.dart';
const generatedMappersFile =
    '$checkedPackageRoot/app/lib/persistence/mappers/sample.g.dart';
const outsideFile = '$checkedPackageRoot/bin/sample.dart';
const testFile = '$checkedPackageRoot/app/test/sample_test.dart';

const kindEnum = 'enum Kind { a, b }';

abstract class EnumRuleTest extends AnalysisRuleTest {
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
    String snippet, {
    bool last = false,
  }) async {
    newFile(path, source);
    final offset = last ? source.lastIndexOf(snippet) : source.indexOf(snippet);
    await assertDiagnosticsInFile(path, [lint(offset, snippet.length)]);
  }

  Future<void> expectCleanIn(String path, String source) async {
    newFile(path, source);
    await assertNoDiagnosticsInFile(path);
  }
}
