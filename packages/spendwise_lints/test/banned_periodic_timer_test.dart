import 'package:spendwise_lints/src/rules/banned_periodic_timer.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/enum_rule_base.dart' show domainFile;
import 'support/lifecycle_rule_base.dart';

const _bootFile = '/home/test/app/lib/boot/sample.dart';

@reflectiveTest
class BannedPeriodicTimerTest extends LifecycleRuleTest {
  @override
  BannedPeriodicTimer createRule() => BannedPeriodicTimer();

  Future<void> test_reports_a_periodic_timer_in_ui() async {
    const source =
        '''
$lifecycleClasses
void start() {
  Timer.periodic(const Duration(seconds: 1), (_) {});
}
''';
    await expectReportIn(uiFile, source, 'Timer.periodic', last: true);
  }

  Future<void> test_reports_a_periodic_timer_dot_shorthand() async {
    const source =
        '''
$lifecycleClasses
Timer start() => .periodic(const Duration(seconds: 1), (_) {});
''';
    await expectReportIn(uiFile, source, 'periodic', last: true);
  }

  Future<void> test_allows_a_plain_timer_in_ui() async {
    await expectCleanIn(uiFile, '''
$lifecycleClasses
void start() {
  Timer(const Duration(seconds: 1), () {});
}
''');
  }

  Future<void> test_allows_a_periodic_timer_in_the_domain() async {
    await expectCleanIn(domainFile, '''
$lifecycleClasses
void start() {
  Timer.periodic(const Duration(seconds: 1), (_) {});
}
''');
  }

  Future<void> test_allows_a_periodic_timer_in_boot() async {
    await expectCleanIn(_bootFile, '''
$lifecycleClasses
void start() {
  Timer.periodic(const Duration(seconds: 1), (_) {});
}
''');
  }

  Future<void> test_allows_generated_files() async {
    await expectCleanIn(generatedFile, '''
$lifecycleClasses
void start() {
  Timer.periodic(const Duration(seconds: 1), (_) {});
}
''');
  }

  Future<void> test_allows_test_files() async {
    await expectCleanIn(testFile, '''
$lifecycleClasses
void start() {
  Timer.periodic(const Duration(seconds: 1), (_) {});
}
''');
  }
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedPeriodicTimerTest);
  });
}
