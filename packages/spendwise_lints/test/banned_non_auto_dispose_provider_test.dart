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

  Future<void> expectKeepAliveAllowedIn(String directory) async {
    final path = '$checkedPackageRoot/app/lib/$directory/sample.dart';
    const form = 'Provider<int>((Ref ref) => 0)';
    await expectCleanIn(path, withMember(declare('kept', form)));
  }

  Future<void> test_allows_a_keep_alive_provider_in_ledger() =>
      expectKeepAliveAllowedIn('ledger');

  Future<void> test_allows_a_keep_alive_provider_in_settings() =>
      expectKeepAliveAllowedIn('settings');

  Future<void> test_allows_a_keep_alive_provider_in_persistence() =>
      expectKeepAliveAllowedIn('persistence');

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

  Future<void> test_reports_every_provider_in_one_declaration_list() async {
    const form = 'Provider<int>((Ref ref) => 0)';
    await expectReportsAt(
      uiFile,
      withMember('final first = $form, second = $form;'),
      ['first', 'second'],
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

  Future<void> test_allows_the_is_auto_dispose_argument() => expectCleanIn(
    projectFile,
    withMember('''
final plain = Provider<int>((Ref ref) => 0, isAutoDispose: true);
final keyed = Provider.family<int, int>(0, isAutoDispose: true);'''),
  );

  Future<void> test_reports_is_auto_dispose_false() => expectReportIn(
    projectFile,
    withMember(
      'final kept = Provider<int>((Ref ref) => 0, isAutoDispose: false);',
    ),
    'kept',
  );
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedNonAutoDisposeProviderTest);
  });
}
