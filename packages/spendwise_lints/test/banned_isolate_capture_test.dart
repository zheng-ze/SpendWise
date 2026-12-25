import 'package:spendwise_lints/src/rules/banned_isolate_capture.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/type_rule_base.dart';

const _stubs = '''
class Isolate {
  static Future<R> run<R>(R Function() task) => Future.value(task());
  static Future<R> other<R>(R Function() task) => Future.value(task());
}
class BuildContext {}
class Ref {}
class WidgetRef extends Ref {}
class State<T> {}
Future<R> runInIsolate<R>(R Function() task) => Isolate.run(task);
int work(int value) => value;
''';

@reflectiveTest
class BannedIsolateCaptureTest extends TypeRuleTest {
  @override
  BannedIsolateCapture createRule() => BannedIsolateCapture();

  Future<void> test_reports_an_explicit_this() async {
    await expectReportIn(domainFile, '''
$_stubs
class A {
  int value = 1;
  Future<int> f() => runInIsolate(() => work(this.value));
}
''', 'this');
  }

  Future<void> test_reports_an_implicit_this_field() async {
    await expectReportIn(
      domainFile,
      '''
$_stubs
class A {
  int value = 1;
  Future<int> f() => runInIsolate(() => work(value));
}
''',
      'value',
      last: true,
    );
  }

  Future<void> test_reports_an_implicit_this_method() async {
    await expectReportIn(
      domainFile,
      '''
$_stubs
class A {
  int read() => 1;
  Future<int> f() => Isolate.run(() => read());
}
''',
      'read',
      last: true,
    );
  }

  Future<void> test_reports_a_captured_ref() async {
    await expectReportIn(
      domainFile,
      '''
$_stubs
Future<int> f(Ref ref) => runInIsolate(() => work(ref.hashCode));
''',
      'ref',
      last: true,
    );
  }

  Future<void> test_reports_a_captured_widget_ref() async {
    await expectReportIn(
      domainFile,
      '''
$_stubs
Future<int> f(WidgetRef ref) => runInIsolate(() => work(ref.hashCode));
''',
      'ref',
      last: true,
    );
  }

  Future<void> test_reports_a_captured_build_context() async {
    await expectReportIn(
      domainFile,
      '''
$_stubs
Future<int> f(BuildContext context) =>
    runInIsolate(() => work(context.hashCode));
''',
      'context',
      last: true,
    );
  }

  Future<void> test_reports_a_captured_state() async {
    await expectReportIn(
      domainFile,
      '''
$_stubs
Future<int> f(State<int> state) => runInIsolate(() => work(state.hashCode));
''',
      'state',
      last: true,
    );
  }

  Future<void> test_allows_data_captured_from_a_local() async {
    await expectCleanIn(domainFile, '''
$_stubs
Future<int> f(int value) => runInIsolate(() => work(value));
''');
  }

  Future<void> test_allows_a_member_of_another_object() async {
    await expectCleanIn(domainFile, '''
$_stubs
class Box {
  int value = 1;
  int read() => 1;
}
Future<int> f(Box box) => runInIsolate(() => work(box.value + box.read()));
''');
  }

  Future<void> test_allows_a_static_member() async {
    await expectCleanIn(domainFile, '''
$_stubs
class A {
  static int shared = 1;
  static int read() => 1;
  Future<int> f() => runInIsolate(() => work(shared + read()));
}
''');
  }

  Future<void> test_allows_a_closure_without_captures() async {
    await expectCleanIn(domainFile, '''
$_stubs
class A {
  int run() => 1;
  Future<int> f() => runInIsolate(() => work(2));
}
''');
  }

  Future<void> test_ignores_other_calls_with_a_this_closure() async {
    await expectCleanIn(domainFile, '''
$_stubs
class A {
  int value = 1;
  int f() => [1].fold(0, (a, b) => a + value);
}
''');
  }

  Future<void> test_allows_a_chained_property_of_another_object() async {
    await expectCleanIn(domainFile, '''
$_stubs
class Box {
  Box? next;
  int value = 1;
}
class A {
  Future<int> f(Box box) => runInIsolate(() => work(box.next?.value ?? 0));
  Future<int> g(Box box) => runInIsolate(() => work(box.next!.value));
}
''');
  }

  Future<void> test_ignores_a_qualified_run_in_isolate_method() async {
    await expectCleanIn(domainFile, '''
$_stubs
class Runner {
  Future<int> runInIsolate(int Function() task) async => task();
}
class A {
  int value = 1;
  Future<int> f(Runner runner) => runner.runInIsolate(() => work(value));
}
''');
  }

  Future<void> test_ignores_a_run_method_on_another_receiver() async {
    await expectCleanIn(domainFile, '''
$_stubs
class Runner {
  Future<int> run(int Function() task) async => task();
}
class A {
  int value = 1;
  Future<int> f(Runner runner) => runner.run(() => work(value));
}
''');
  }

  Future<void> test_ignores_another_isolate_method() async {
    await expectCleanIn(domainFile, '''
$_stubs
class Other {
  static Future<int> other(int Function() task) async => task();
}
class A {
  int value = 1;
  Future<int> f() => Other.other(() => work(value));
}
''');
  }

  Future<void> test_ignores_another_static_method_on_isolate() async {
    await expectCleanIn(domainFile, '''
$_stubs
class A {
  int value = 1;
  Future<int> f() => Isolate.other(() => work(value));
}
''');
  }

  Future<void> test_ignores_a_non_closure_argument() async {
    await expectCleanIn(domainFile, '''
$_stubs
Future<int> f(int Function() task) => runInIsolate(task);
''');
  }

  Future<void> test_ignores_test_files() async {
    await expectCleanIn(testFile, '''
$_stubs
class A {
  int value = 1;
  Future<int> f() => runInIsolate(() => work(value));
}
''');
  }

  Future<void> test_allows_a_factory_constructor() async {
    await expectCleanIn(domainFile, '''
$_stubs
class Foo {
  Foo();
  factory Foo.fromJson(int s) => Foo();
}
class A {
  Future<Foo> f(int s) => Isolate.run(() => Foo.fromJson(s));
}
''');
  }

  Future<void> test_allows_a_cascade_on_a_new_list() async {
    await expectCleanIn(domainFile, '''
$_stubs
class A {
  Future<List<int>> f(int s) => Isolate.run(() => <int>[]..add(s));
}
''');
  }

  Future<void> test_reports_a_tear_off_of_an_instance_method() async {
    await expectReportIn(
      domainFile,
      '''
$_stubs
class A {
  int load() => 1;
  Future<int> f() => Isolate.run(load);
}
''',
      'load',
      last: true,
    );
  }

  Future<void> test_reports_a_tear_off_through_this() async {
    await expectReportIn(
      domainFile,
      '''
$_stubs
class A {
  int load() => 1;
  Future<int> f() => Isolate.run(this.load);
}
''',
      'this.load',
      last: true,
    );
  }

  Future<void> test_allows_a_tear_off_of_a_static_method() async {
    await expectCleanIn(domainFile, '''
$_stubs
class A {
  static int load() => 1;
  Future<int> f() => Isolate.run(load);
}
''');
  }

  Future<void> test_allows_a_function_held_in_a_field() async {
    await expectCleanIn(domainFile, '''
$_stubs
class A {
  final int Function() load = () => 1;
  Future<int> f() => Isolate.run(load);
}
''');
  }

  Future<void> test_allows_a_tear_off_of_another_object() async {
    await expectCleanIn(domainFile, '''
$_stubs
class Box { int load() => 1; }
Future<int> f(Box box) => Isolate.run(box.load);
''');
  }
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedIsolateCaptureTest);
  });
}
