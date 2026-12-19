import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';

const domainFile = '/home/test/packages/domain/lib/src/sample.dart';
const mappersFile = '/home/test/app/lib/persistence/mappers/sample.dart';
const storeFile = '/home/test/app/lib/persistence/store/sample.dart';
const settingsFile = '/home/test/app/lib/settings/sample.dart';
const uiFile = '/home/test/app/lib/ui/sample.dart';
const generatedFile = '/home/test/app/lib/persistence/sample.g.dart';
const testFile = '/home/test/app/test/sample_test.dart';

const kindEnum = 'enum Kind { a, b }';

/// Base for rule tests that place a source in a chosen path.
abstract class EnumRuleTest extends AnalysisRuleTest {
  AnalysisRule createRule();

  @override
  void setUp() {
    rule = createRule();
    super.setUp();
  }

  /// Expects exactly one report in [path], on [snippet] within [source].
  Future<void> expectReportIn(
    String path,
    String source,
    String snippet,
  ) async {
    newFile(path, source);
    await assertDiagnosticsInFile(path, [
      lint(source.indexOf(snippet), snippet.length),
    ]);
  }

  Future<void> expectCleanIn(String path, String source) async {
    newFile(path, source);
    await assertNoDiagnosticsInFile(path);
  }
}
