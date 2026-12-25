import 'package:spendwise_lints/src/rules/banned_non_top_level_provider.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/package_root.dart';
import 'support/riverpod_rule_base.dart';

@reflectiveTest
class BannedNonTopLevelProviderTest extends RiverpodRuleTest {
  @override
  BannedNonTopLevelProvider createRule() => BannedNonTopLevelProvider();

  String withMember(String member) =>
      '''
$riverpodClasses
$member
''';

  Future<void>
  test_allows_every_constructor_form_as_a_top_level_initializer() async {
    final declarations = [
      for (final name in providerNames)
        for (final (index, form) in providerForms(name).indexed)
          'final ${name.toLowerCase()}$index = $form;',
    ];
    await expectCleanIn(uiFile, withMember(declarations.join('\n')));
  }

  Future<void> test_allows_a_private_top_level_provider() async {
    await expectCleanIn(
      uiFile,
      withMember('final _hidden = Provider<int>((Ref ref) => 0);'),
    );
  }

  Future<void> test_reports_every_constructor_form_inside_a_function() async {
    for (final name in providerNames) {
      final forms = providerForms(name);
      final body = [
        for (final (index, form) in forms.indexed) 'final p$index = $form;',
      ].join('\n  ');
      final path = '$checkedPackageRoot/app/lib/ui/function_$name.dart';
      await expectReportsAt(
        path,
        withMember('void make() {\n  $body\n}'),
        forms,
      );
    }
  }

  String get staticBuilderClasses => '''
class Ref {}
class Provider<T> {
  Provider(Object? create);
  static Provider<T> autoDispose<T>(Object? create) => throw 0;
}
''';

  Future<void> test_reports_a_static_builder_method_inside_a_function() async {
    const form = 'Provider.autoDispose<int>((Ref ref) => 0)';
    await expectReportIn(
      uiFile,
      '$staticBuilderClasses\nvoid make() {\n  final created = $form;\n}',
      form,
    );
  }

  Future<void>
  test_allows_a_static_builder_method_as_a_top_level_initializer() async {
    await expectCleanIn(
      uiFile,
      '${staticBuilderClasses}final shared = Provider.autoDispose<int>((Ref ref) => 0);',
    );
  }

  Future<void> test_allows_a_named_constructor_of_a_provider_class() async {
    await expectCleanIn(uiFile, '''
class Provider<T> {
  Provider(Object? create);
  Provider.named(Object? create);
}
void make() {
  Provider.named(1);
}''');
  }

  Future<void> test_allows_a_static_method_of_a_provider_class() async {
    await expectCleanIn(uiFile, '''
class Provider<T> {
  Provider(Object? create);
  static int of(Object? scope) => 0;
}
void make() {
  Provider.of(1);
}''');
  }

  Future<void> test_allows_a_function_named_like_a_provider() async {
    await expectCleanIn(uiFile, '''
int Provider(int value) => value;
int make() => Provider(1);''');
  }

  Future<void> test_allows_a_provider_named_member_of_a_call_result() async {
    await expectCleanIn(uiFile, '''
class Factory {
  Factory get autoDispose => this;
  Object? call(Object? create) => create;
}
class Holder {
  Factory get Provider => Factory();
}
Holder lookup() => Holder();
void make() {
  lookup().Provider.autoDispose(1);
}''');
  }

  Future<void> test_reports_a_provider_created_in_build() async {
    const form = 'Provider<int>((Ref ref) => 0)';
    await expectReportIn(
      uiFile,
      withMember('''
class Screen {
  Widget build(BuildContext context) {
    final created = $form;
    return Widget();
  }
}'''),
      form,
    );
  }

  Future<void> test_reports_a_provider_passed_as_an_argument() async {
    const form = 'Provider<int>((Ref ref) => 1)';
    await expectReportIn(
      uiFile,
      withMember('''
int read(Ref ref) => ref.watch($form);'''),
      form,
    );
  }

  Future<void> test_reports_a_provider_in_a_static_field() async {
    const form = 'Provider<int>((Ref ref) => 2)';
    await expectReportIn(
      uiFile,
      withMember('class Holder {\n  static final held = $form;\n}'),
      form,
    );
  }

  Future<void> test_reports_a_provider_in_an_instance_field() async {
    const form = 'Provider<int>((Ref ref) => 3)';
    await expectReportIn(
      uiFile,
      withMember('class Holder {\n  final held = $form;\n}'),
      form,
    );
  }

  Future<void> test_reports_a_provider_inside_a_collection_literal() async {
    const form = 'Provider<int>((Ref ref) => 4)';
    await expectReportIn(uiFile, withMember('final grouped = [$form];'), form);
  }

  Future<void>
  test_reports_a_provider_nested_in_another_providers_body() async {
    const inner = 'Provider<int>((Ref ref) => 5)';
    await expectReportIn(
      uiFile,
      withMember('''
final outer = Provider<int>((Ref ref) {
  final nested = $inner;
  return ref.watch(nested);
});'''),
      inner,
    );
  }

  Future<void> test_reports_a_family_created_in_a_function() async {
    const form = 'Provider.family<int, int>((Ref ref, int a) => a)';
    await expectReportIn(
      uiFile,
      withMember('void make() {\n  $form;\n}'),
      form,
    );
  }

  Future<void> test_allows_calling_a_top_level_family() async {
    await expectCleanIn(
      uiFile,
      withMember('''
ProviderBase<int> byId(int id) => throw 0;
void use(Ref ref) {
  ref.watch(byId(1));
}'''),
    );
  }

  Future<void> test_ignores_unrelated_classes() async {
    await expectCleanIn(
      uiFile,
      withMember('''
class Provide {
  Provide(Object? create);
  static Provide autoDispose(Object? create) => Provide(create);
}
void make() {
  Provide(1);
  Provide.autoDispose(2);
}'''),
    );
  }

  Future<void> test_ignores_test_files() async {
    await expectCleanIn(
      testFile,
      withMember('void make() {\n  Provider<int>((Ref ref) => 0);\n}'),
    );
  }

  Future<void> test_ignores_generated_files() async {
    await expectCleanIn(
      generatedFile,
      withMember('void make() {\n  Provider<int>((Ref ref) => 0);\n}'),
    );
  }

  Future<void> test_reports_a_dot_shorthand_provider_in_a_function() =>
      expectReportIn(
        uiFile,
        withMember('''
void make() {
  Provider<int> local = .new((Ref ref) => 0);
}'''),
        '.new((Ref ref) => 0)',
      );
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedNonTopLevelProviderTest);
  });
}
