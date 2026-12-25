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

  Future<void> test_allows_add_on_a_user_defined_date_time() async {
    await assertNoDiagnostics('''
class DateTime {
  DateTime add(Duration duration) => this;
  DateTime subtract(Duration duration) => this;
}

DateTime f(DateTime d) => d.add(const Duration(days: 1)).subtract(const Duration(days: 1));
''');
  }

  Future<void> test_allows_in_days_after_another_method() async {
    await assertNoDiagnostics('''
$_dateTimeMembers
extension on DateTime {
  _Elapsed span(DateTime other) => _Elapsed();
}

int f(DateTime a, DateTime b) => a.span(b).inDays;
''');
  }

  Future<void> test_allows_difference_in_days_on_another_type() async {
    await assertNoDiagnostics('''
$_dateTimeMembers
class Moment {
  _Elapsed difference(Moment other) => _Elapsed();
}

int f(Moment a, Moment b) => a.difference(b).inDays;
''');
  }

  Future<void> test_reports_in_days_of_a_local_difference() async {
    const source =
        '''
$_dateTimeMembers
int f(DateTime a, DateTime b) { final d = a.difference(b); return d.inDays; }
''';
    await assertDiagnostics(source, [
      lint(source.indexOf('d.inDays'), 'd.inDays'.length),
    ]);
  }

  Future<void> test_reports_in_days_of_a_parenthesised_difference() async {
    const source =
        '''
$_dateTimeMembers
int f(DateTime a, DateTime b) => (a.difference(b)).inDays;
''';
    await assertDiagnostics(source, [
      lint(
        source.indexOf('(a.difference(b)).inDays'),
        '(a.difference(b)).inDays'.length,
      ),
    ]);
  }

  Future<void> test_reports_an_implicit_add() async {
    const source =
        '''
$_dateTimeMembers
extension X on DateTime { DateTime get next => add(const Duration(days: 1)); }
''';
    await assertDiagnostics(source, [
      lint(
        source.indexOf('add(const Duration(days: 1))'),
        'add(const Duration(days: 1))'.length,
      ),
    ]);
  }

  Future<void> test_reports_an_implicit_subtract() async {
    const source =
        '''
$_dateTimeMembers
extension X on DateTime { DateTime get last => subtract(const Duration(days: 1)); }
''';
    await assertDiagnostics(source, [
      lint(
        source.indexOf('subtract(const Duration(days: 1))'),
        'subtract(const Duration(days: 1))'.length,
      ),
    ]);
  }

  Future<void> test_reports_an_implicit_difference_in_days() async {
    const source =
        '''
$_dateTimeMembers
extension X on DateTime { int since(DateTime o) => difference(o).inDays; }
''';
    await assertDiagnostics(source, [
      lint(
        source.indexOf('difference(o).inDays'),
        'difference(o).inDays'.length,
      ),
    ]);
  }

  Future<void> test_reports_hours_divided_into_days() async {
    const source =
        '''
$_dateTimeMembers
int f(DateTime a, DateTime b) => a.difference(b).inHours ~/ 24;
''';
    await assertDiagnostics(source, [
      lint(
        source.indexOf('a.difference(b).inHours ~/ 24'),
        'a.difference(b).inHours ~/ 24'.length,
      ),
    ]);
  }

  Future<void> test_allows_hours_divided_by_another_number() async {
    await assertNoDiagnostics('''
$_dateTimeMembers
int f(DateTime a, DateTime b) => a.difference(b).inHours ~/ 12;
''');
  }

  Future<void> test_allows_in_days_of_a_plain_duration() async {
    await assertNoDiagnostics('''
extension on Duration {
  int get inDays => 0;
  int get inHours => 0;
}
$_dateTimeMembers
int f(Duration d) { final e = d; return e.inDays + d.inHours ~/ 24; }
''');
  }

  Future<void> test_allows_in_days_of_a_reassigned_local() async {
    await assertNoDiagnostics('''
$_dateTimeMembers
int f(DateTime a, DateTime b, _Elapsed other) { var d = a.difference(b); d = other; return d.inDays; }
''');
  }

  Future<void> test_allows_a_local_function_named_add() async {
    await assertNoDiagnostics('''
$_dateTimeMembers
extension X on DateTime { int get c { int add(int v) => v; return add(1); } }
''');
  }
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedDateArithmeticTest);
  });
}
