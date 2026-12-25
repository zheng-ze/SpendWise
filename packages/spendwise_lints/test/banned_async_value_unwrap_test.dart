import 'package:spendwise_lints/src/rules/banned_async_value_unwrap.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/riverpod_rule_base.dart';

@reflectiveTest
class BannedAsyncValueUnwrapTest extends RiverpodRuleTest {
  @override
  BannedAsyncValueUnwrap createRule() => BannedAsyncValueUnwrap();

  String withMember(String member) =>
      '''
$riverpodClasses
final asyncSource = Provider<AsyncValue<int>>((Ref ref) => AsyncValue<int>());
$member
''';

  String inFunction(String parameters, String body) =>
      withMember('void use($parameters) {\n  $body\n}');

  Future<void> test_reports_force_unwrap_of_value() async {
    await expectReportIn(
      uiFile,
      inFunction('AsyncValue<int> data', 'data.value!;'),
      'data.value!',
    );
  }

  Future<void> test_reports_force_unwrap_of_a_watched_value() async {
    await expectReportIn(
      uiFile,
      inFunction('Ref ref', 'ref.watch(asyncSource).value!;'),
      'ref.watch(asyncSource).value!',
    );
  }

  Future<void> test_reports_force_unwrap_on_a_subtype() async {
    await expectReportIn(
      uiFile,
      inFunction('AsyncData<int> data', 'data.value!;'),
      'data.value!',
    );
  }

  Future<void> test_reports_force_unwrap_through_a_nested_property() async {
    await expectReportIn(
      uiFile,
      withMember('''
class Holder {
  AsyncValue<int> data = AsyncValue<int>();
}
void use(Holder holder) {
  holder.data.value!;
}'''),
      'holder.data.value!',
    );
  }

  Future<void> test_reports_require_value_on_an_identifier() async {
    await expectReportIn(
      uiFile,
      inFunction('AsyncValue<int> data', 'data.requireValue;'),
      'data.requireValue',
    );
  }

  Future<void> test_reports_require_value_on_a_watched_value() async {
    await expectReportIn(
      uiFile,
      inFunction('Ref ref', 'ref.watch(asyncSource).requireValue;'),
      'ref.watch(asyncSource).requireValue',
    );
  }

  Future<void> test_allows_incrementing_a_non_nullable_value() async {
    await expectCleanIn(
      uiFile,
      withMember('''
class Tally extends AsyncValue<int> {
  int get value => 0;
  set value(int next) {}
}
void bump(Tally tally) {
  tally.value++;
}'''),
    );
  }

  Future<void> test_reports_require_value_with_a_force_unwrap_once() async {
    await expectReportIn(
      uiFile,
      inFunction('AsyncValue<int?> data', 'data.requireValue!;'),
      'data.requireValue',
    );
  }

  Future<void> test_allows_value_without_a_force_unwrap() async {
    await expectCleanIn(
      uiFile,
      inFunction(
        'AsyncValue<int> data',
        'final value = data.value;\n  print(value);',
      ),
    );
  }

  Future<void> test_allows_value_with_a_default() async {
    await expectCleanIn(
      uiFile,
      inFunction(
        'AsyncValue<int> data',
        'final value = data.value ?? 0;\n  print(value);',
      ),
    );
  }

  Future<void> test_allows_other_async_value_members() async {
    await expectCleanIn(
      uiFile,
      inFunction('AsyncValue<int> data', 'data.hasValue;'),
    );
  }

  Future<void> test_ignores_force_unwrap_on_other_types() async {
    await expectCleanIn(
      uiFile,
      withMember('''
class Box {
  int? value;
  int get requireValue => 0;
}
void use(Box box, List<int?> list) {
  box.value!;
  box.requireValue;
  list.first!;
}'''),
    );
  }

  Future<void> test_ignores_force_unwrap_of_a_different_member() async {
    await expectCleanIn(
      uiFile,
      withMember('''
class Wrapper {
  int? value;
}
class Holder extends AsyncValue<int> {
  Wrapper? wrapper;
}
void use(Holder holder) {
  holder.wrapper!;
}'''),
    );
  }

  Future<void> test_ignores_test_files() async {
    await expectCleanIn(
      testFile,
      inFunction('AsyncValue<int> data', 'data.value!;\n  data.requireValue;'),
    );
  }

  Future<void> test_ignores_generated_files() async {
    await expectCleanIn(
      generatedFile,
      inFunction('AsyncValue<int> data', 'data.value!;\n  data.requireValue;'),
    );
  }

  Future<void> test_reports_a_parenthesised_value_assertion() => expectReportIn(
    uiFile,
    inFunction('AsyncValue<int> a', '(a.value)!;'),
    '(a.value)!',
  );
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedAsyncValueUnwrapTest);
  });
}
