import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/canary_rule.dart';

const _declarations = '''
void canaryBanned() {}
void canaryAllowed() {}
''';

@reflectiveTest
class CanaryRuleTest extends AnalysisRuleTest {
  @override
  void setUp() {
    rule = CanaryRule();
    super.setUp();
  }

  Future<void> test_reports_the_banned_call() async {
    const source =
        '''
$_declarations
void f() {
  canaryBanned();
}
''';
    final offset = source.indexOf('canaryBanned();');
    await assertDiagnostics(source, [lint(offset, 'canaryBanned()'.length)]);
  }

  Future<void> test_stays_silent_on_the_allowed_call() async {
    await assertNoDiagnostics('''
$_declarations
void f() {
  canaryAllowed();
}
''');
  }
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(CanaryRuleTest);
  });
}
