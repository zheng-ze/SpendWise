import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';

import 'sample_paths.dart';

export 'sample_paths.dart';

const kindEnum = 'enum Kind { a, b }';

abstract class PathRuleTest extends AnalysisRuleTest {
  @override
  String get testPackageRootPath => checkedPackageRoot;

  String get preamble => '';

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
    newFile(path, '$preamble$source');
    final offset = last ? source.lastIndexOf(snippet) : source.indexOf(snippet);
    await assertDiagnosticsInFile(path, [
      lint(preamble.length + offset, snippet.length),
    ]);
  }

  Future<void> expectCleanIn(String path, String source) async {
    newFile(path, '$preamble$source');
    await assertNoDiagnosticsInFile(path);
  }
}
