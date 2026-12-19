import 'package:spendwise_lints/src/rules/banned_non_auto_dispose_provider.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/package_root.dart';
import 'support/riverpod_rule_base.dart';

const _keepAliveForms = [0, 1, 3];
const _autoDisposeForms = [2, 4, 5];

@reflectiveTest
class BannedNonAutoDisposeProviderTest extends RiverpodRuleTest {
  @override
  BannedNonAutoDisposeProvider createRule() => BannedNonAutoDisposeProvider();

  String withMember(String member) =>
      '''
$riverpodClasses
$member
''';

  String declare(String name, String form) => 'final $name = $form;';

  Future<void> test_reports_every_keep_alive_form_of_every_constructor() async {
    for (final name in providerNames) {
      final forms = providerForms(name);
      final members = [
        for (final index in _keepAliveForms)
          declare('kept$index', forms[index]),
      ];
      final path = '$checkedPackageRoot/app/lib/ui/keep_$name.dart';
      await expectReportsAt(path, withMember(members.join('\n')), [
        for (final index in _keepAliveForms) 'kept$index',
      ]);
    }
  }

  Future<void>
  test_allows_every_auto_dispose_form_of_every_constructor() async {
    for (final name in providerNames) {
      final forms = providerForms(name);
      final members = [
        for (final index in _autoDisposeForms)
          declare('disposed$index', forms[index]),
      ];
      final path = '$checkedPackageRoot/app/lib/ui/dispose_$name.dart';
      await expectCleanIn(path, withMember(members.join('\n')));
    }
  }

  Future<void> test_reports_a_private_provider() async {
    await expectReportIn(
      uiFile,
      withMember(declare('_hidden', 'Provider<int>((Ref ref) => 0)')),
      '_hidden',
    );
  }

  Future<void> test_allows_the_boot_seam() async {
    await expectCleanIn(
      bootFile,
      withMember(declare('ledgerProvider', 'Provider<int>((Ref ref) => 0)')),
    );
  }

  Future<void> test_allows_each_named_app_lifetime_provider() async {
    const names = [
      'settingsRootViewModelProvider',
      'enrollmentFlowOpenProvider',
      'syncEnrollmentViewModelProvider',
      'backendPickerViewModelProvider',
    ];
    final members = [
      for (final name in names) declare(name, 'Provider<int>((Ref ref) => 0)'),
    ];
    await expectCleanIn(uiFile, withMember(members.join('\n')));
  }

  Future<void>
  test_reports_a_name_that_only_resembles_a_named_provider() async {
    await expectReportIn(
      uiFile,
      withMember(
        declare(
          'settingsRootViewModelProvider2',
          'Provider<int>((Ref ref) => 0)',
        ),
      ),
      'settingsRootViewModelProvider2',
    );
  }

  Future<void> test_ignores_top_level_values_that_are_not_providers() async {
    await expectCleanIn(
      uiFile,
      withMember('''
final answer = 42;
final counter = Counter();
final plain = <int>[];'''),
    );
  }

  Future<void>
  test_ignores_a_top_level_provider_without_an_initializer() async {
    await expectCleanIn(uiFile, withMember('late Provider<int> deferred;'));
  }

  Future<void>
  test_reports_a_provider_declared_after_a_named_one_in_a_list() async {
    const form = 'Provider<int>((Ref ref) => 0)';
    await expectReportIn(
      uiFile,
      withMember('final settingsRootViewModelProvider = $form, other = $form;'),
      'other',
    );
  }

  Future<void> test_ignores_providers_created_in_functions() async {
    await expectCleanIn(
      uiFile,
      withMember(
        'void make() {\n  final p = Provider<int>((Ref ref) => 0);\n}',
      ),
    );
  }

  Future<void> test_ignores_test_files() async {
    await expectCleanIn(
      testFile,
      withMember(declare('kept', 'Provider<int>((Ref ref) => 0)')),
    );
  }

  Future<void> test_ignores_generated_files() async {
    await expectCleanIn(
      generatedFile,
      withMember(declare('kept', 'Provider<int>((Ref ref) => 0)')),
    );
  }
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedNonAutoDisposeProviderTest);
  });
}
