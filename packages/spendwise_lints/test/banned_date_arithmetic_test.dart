import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:spendwise_lints/src/rules/banned_date_arithmetic.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

const _dateTimeMembers = '''
extension on DateTime {
  DateTime add(Duration duration) => this;
  DateTime subtract(Duration duration) => this;
  _Elapsed difference(DateTime other) => _Elapsed();
}

class _Elapsed {
  int get inDays => 0;
  int get inHours => 0;
}
''';
const _timeSeamFile = '/home/test/packages/domain/lib/src/time/days.dart';

@reflectiveTest
class BannedDateArithmeticTest extends AnalysisRuleTest {
  @override
  void setUp() {
    rule = BannedDateArithmetic();
    super.setUp();
  }

  Future<void> test_reports_add() async {
    const source =
        '''
$_dateTimeMembers
DateTime f(DateTime d) => d.add(const Duration(days: 1));
''';
    await assertDiagnostics(source, [
      lint(source.indexOf('d.add'), 'd.add(const Duration(days: 1))'.length),
    ]);
  }

  Future<void> test_reports_subtract() async {
    const source =
        '''
$_dateTimeMembers
DateTime f(DateTime d) => d.subtract(const Duration(hours: 1));
''';
    await assertDiagnostics(source, [
      lint(
        source.indexOf('d.subtract'),
        'd.subtract(const Duration(hours: 1))'.length,
      ),
    ]);
  }

  Future<void> test_reports_difference_in_days() async {
    const source =
        '''
$_dateTimeMembers
int f(DateTime a, DateTime b) => a.difference(b).inDays;
''';
    await assertDiagnostics(source, [
      lint(source.indexOf('a.difference'), 'a.difference(b).inDays'.length),
    ]);
  }

  Future<void> test_allows_difference_in_hours() async {
    await assertNoDiagnostics('''
$_dateTimeMembers
int f(DateTime a, DateTime b) => a.difference(b).inHours;
''');
  }

  Future<void> test_allows_add_on_other_types() async {
    await assertNoDiagnostics('''
void f(List<int> l, Set<int> s) {
  l.add(1);
  s.add(1);
}
''');
  }

  Future<void> test_allows_the_time_seam() async {
    newFile(_timeSeamFile, '''
$_dateTimeMembers
DateTime f(DateTime d) => d.add(const Duration(days: 1));
''');
    await assertNoDiagnosticsInFile(_timeSeamFile);
  }
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedDateArithmeticTest);
  });
}
