import 'package:spendwise_lints/src/rules/banned_external_state_assignment.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/riverpod_rule_base.dart';

@reflectiveTest
class BannedExternalStateAssignmentTest extends RiverpodRuleTest {
  @override
  BannedExternalStateAssignment createRule() => BannedExternalStateAssignment();

  String withMember(String member) =>
      '''
$riverpodClasses
class Loader extends AsyncNotifier<int> {
  Future<int> build() async => 0;
}
final counterSource = NotifierProvider<Counter, int>(() => Counter());
$member
''';

  String inFunction(String parameters, String body) =>
      withMember('void change($parameters) {\n  $body\n}');

  Future<void> test_reports_assignment_on_a_notifier_parameter() async {
    await expectReportOnName(
      uiFile,
      inFunction('Counter counter', 'counter.state = 1;'),
      'counter.state = 1;',
      'state',
    );
  }

  Future<void> test_reports_assignment_through_a_provider_notifier() async {
    await expectReportOnName(
      uiFile,
      inFunction('Ref ref', 'ref.read(counterSource.notifier).state = 1;'),
      'ref.read(counterSource.notifier).state = 1;',
      'state',
    );
  }

  Future<void> test_reports_compound_assignment() async {
    await expectReportOnName(
      uiFile,
      inFunction('Counter counter', 'counter.state += 1;'),
      'counter.state += 1;',
      'state',
    );
  }

  Future<void> test_reports_postfix_increment() async {
    await expectReportOnName(
      uiFile,
      inFunction('Counter counter', 'counter.state++;'),
      'counter.state++;',
      'state',
    );
  }

  Future<void> test_reports_prefix_decrement() async {
    await expectReportOnName(
      uiFile,
      inFunction('Counter counter', '--counter.state;'),
      '--counter.state;',
      'state',
    );
  }

  Future<void> test_reports_assignment_in_a_cascade() async {
    await expectReportOnName(
      uiFile,
      inFunction('Counter counter', 'counter..state = 1;'),
      'counter..state = 1;',
      'state',
    );
  }

  Future<void> test_reports_assignment_on_an_async_notifier() async {
    await expectReportOnName(
      uiFile,
      inFunction('Loader loader', 'loader.state = AsyncValue<int>();'),
      'loader.state = AsyncValue<int>();',
      'state',
    );
  }

  Future<void> test_reports_assignment_on_a_state_controller() async {
    await expectReportOnName(
      uiFile,
      inFunction('StateController<int> controller', 'controller.state = 2;'),
      'controller.state = 2;',
      'state',
    );
  }

  Future<void>
  test_reports_assignment_on_another_instance_inside_a_notifier() async {
    await expectReportOnName(
      uiFile,
      withMember('''
class Owner extends Counter {
  void copy(Counter other) {
    other.state = 3;
  }
}'''),
      'other.state = 3;',
      'state',
    );
  }

  Future<void> test_reports_assignment_on_a_state_notifier() async {
    await expectReportOnName(
      uiFile,
      withMember('''
class StateNotifier<S> {
  S state;
  StateNotifier(this.state);
}
void change(StateNotifier<int> notifier) {
  notifier.state = 1;
}'''),
      'notifier.state = 1;',
      'state',
    );
  }

  Future<void> test_reports_assignment_on_a_stream_notifier() async {
    await expectReportOnName(
      uiFile,
      withMember('''
class StreamNotifier<S> {
  S state;
  StreamNotifier(this.state);
}
void change(StreamNotifier<int> notifier) {
  notifier.state = 1;
}'''),
      'notifier.state = 1;',
      'state',
    );
  }

  Future<void> test_allows_assignment_to_the_implicit_this_state() async {
    await expectCleanIn(
      uiFile,
      withMember('''
class Owner extends Counter {
  void reset() {
    state = 0;
    state += 1;
    state++;
    --state;
  }
}'''),
    );
  }

  Future<void> test_allows_assignment_through_this_and_super() async {
    await expectCleanIn(
      uiFile,
      withMember('''
class Owner extends Counter {
  void reset() {
    this.state = 0;
    super.state = 1;
  }
}'''),
    );
  }

  Future<void> test_allows_assignment_in_a_closure_inside_the_notifier() async {
    await expectCleanIn(
      uiFile,
      withMember('''
class Owner extends Counter {
  void later() {
    final apply = () => state = 4;
    apply();
  }
}'''),
    );
  }

  Future<void> test_allows_reading_state_from_outside() async {
    await expectCleanIn(
      uiFile,
      inFunction(
        'Counter counter',
        'final value = counter.state;\n  print(value);',
      ),
    );
  }

  Future<void> test_ignores_state_on_a_type_that_is_not_a_notifier() async {
    await expectCleanIn(
      uiFile,
      withMember('''
class Machine {
  int state = 0;
}
void change(Machine machine) {
  machine.state = 1;
  machine.state++;
  machine.state += 2;
}'''),
    );
  }

  Future<void> test_allows_negating_the_state_of_a_notifier() async {
    await expectCleanIn(
      uiFile,
      inFunction(
        'Counter counter',
        'final negated = -counter.state;\n  print(negated);',
      ),
    );
  }

  Future<void> test_allows_asserting_the_state_is_not_null() async {
    await expectCleanIn(
      uiFile,
      withMember('''
class Maybe extends Notifier<int?> {
  int? build() => null;
}
void read(Maybe maybe) {
  final value = maybe.state!;
  print(value);
}'''),
    );
  }

  Future<void> test_ignores_other_properties_of_a_notifier() async {
    await expectCleanIn(
      uiFile,
      withMember('''
class Owner extends Counter {
  int stateless = 0;
}
void change(Owner owner) {
  owner.stateless = 1;
}'''),
    );
  }

  Future<void> test_ignores_test_files() async {
    await expectCleanIn(
      testFile,
      inFunction('Counter counter', 'counter.state = 1;'),
    );
  }

  Future<void> test_ignores_generated_files() async {
    await expectCleanIn(
      generatedFile,
      inFunction('Counter counter', 'counter.state = 1;'),
    );
  }
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedExternalStateAssignmentTest);
  });
}
