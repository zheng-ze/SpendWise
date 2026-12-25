import 'package:spendwise_lints/src/rules/banned_ref_read_in_build.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/package_root.dart';
import 'support/riverpod_rule_base.dart';

@reflectiveTest
class BannedRefReadInBuildTest extends RiverpodRuleTest {
  @override
  BannedRefReadInBuild createRule() => BannedRefReadInBuild();

  String withMember(String member) =>
      '''
$riverpodClasses
final source = Provider<int>((Ref ref) => 0);
final counterSource = NotifierProvider<Counter, int>(() => Counter());
ProviderBase<int> byId(int id) => throw 0;
$member
''';

  String inWidgetBuild(String body) => withMember('''
class Screen {
  Widget build(BuildContext context, WidgetRef ref) {
    $body
    return Widget();
  }
}''');

  Future<void> test_reports_read_in_a_widget_build() async {
    await expectReportOnName(
      uiFile,
      inWidgetBuild('ref.read(source);'),
      'ref.read(source);',
      'read',
    );
  }

  Future<void> test_reports_read_in_notifier_build() async {
    await expectReportOnName(
      uiFile,
      withMember('''
class Owner extends Counter {
  int build() {
    return ref.read(source);
  }
}'''),
      'ref.read(source);',
      'read',
    );
  }

  Future<void> test_reports_read_in_every_provider_create_callback() async {
    for (final name in providerNames) {
      final notifierLike = name.contains('Notifier') || name.contains('Change');
      final path = '$checkedPackageRoot/app/lib/ui/read_$name.dart';
      if (notifierLike) continue;
      final source = withMember(
        'final p = $name((Ref ref) => ref.read(source));',
      );
      await expectReportOnName(path, source, 'ref.read(source)', 'read');
    }
  }

  Future<void>
  test_reports_read_in_auto_dispose_and_family_create_callbacks() async {
    const call = 'ref.read(source)';
    const source = '''
final a = Provider.autoDispose<int>((Ref ref) => ref.read(source));
final b = Provider.family<int, int>((Ref ref, int x) => ref.read(source));''';
    final text = withMember(source);
    newFile(uiFile, text);
    final first = text.indexOf(call) + 'ref.'.length;
    final second = text.lastIndexOf(call) + 'ref.'.length;
    await assertDiagnosticsInFile(uiFile, [
      lint(first, 'read'.length),
      lint(second, 'read'.length),
    ]);
  }

  Future<void> test_reports_read_in_a_builder_callback_inside_build() async {
    await expectReportOnName(
      uiFile,
      inWidgetBuild('''
Builder(builder: (BuildContext inner) {
      ref.read(source);
      return Widget();
    });'''),
      'ref.read(source);',
      'read',
    );
  }

  Future<void> test_reports_read_of_a_family_instance() async {
    await expectReportOnName(
      uiFile,
      inWidgetBuild('ref.read(byId(1));'),
      'ref.read(byId(1));',
      'read',
    );
  }

  Future<void> test_reports_read_of_a_non_notifier_member() async {
    await expectReportOnName(
      uiFile,
      inWidgetBuild('ref.read(source.future);'),
      'ref.read(source.future);',
      'read',
    );
  }

  Future<void> test_allows_read_of_a_notifier_in_build() async {
    await expectCleanIn(
      uiFile,
      inWidgetBuild('ref.read(counterSource.notifier);'),
    );
  }

  Future<void> test_allows_read_of_a_family_notifier_in_build() async {
    await expectCleanIn(uiFile, inWidgetBuild('ref.read(byId(1).notifier);'));
  }

  Future<void>
  test_allows_read_of_a_notifier_in_a_provider_create_callback() async {
    await expectCleanIn(
      uiFile,
      withMember(
        'final p = Provider<int>((Ref ref) {\n  ref.read(counterSource.notifier);\n  return 0;\n});',
      ),
    );
  }

  Future<void> test_allows_read_in_a_widget_callback() async {
    await expectCleanIn(
      uiFile,
      inWidgetBuild('Button(onPressed: () {\n      ref.read(source);\n    });'),
    );
  }

  Future<void> test_allows_read_in_an_on_dispose_callback() async {
    await expectCleanIn(
      uiFile,
      withMember('''
final p = Provider<int>((Ref ref) {
  ref.onDispose(() {
    ref.read(source);
  });
  return 0;
});'''),
    );
  }

  Future<void> test_allows_read_in_a_notifier_method() async {
    await expectCleanIn(
      uiFile,
      withMember('''
class Owner extends Counter {
  void refresh() {
    ref.read(source);
  }
}'''),
    );
  }

  Future<void> test_allows_read_in_a_top_level_function() async {
    await expectCleanIn(
      uiFile,
      withMember('void helper(WidgetRef ref) {\n  ref.read(source);\n}'),
    );
  }

  Future<void> test_allows_watch_in_build() async {
    await expectCleanIn(uiFile, inWidgetBuild('ref.watch(source);'));
  }

  Future<void> test_ignores_read_on_a_type_that_is_not_a_ref() async {
    await expectCleanIn(
      uiFile,
      withMember('''
class Cache {
  int read(int key) => key;
}
class Screen {
  Widget build(BuildContext context, Cache cache) {
    cache.read(1);
    return Widget();
  }
}'''),
    );
  }

  Future<void> test_ignores_test_files() async {
    await expectCleanIn(testFile, inWidgetBuild('ref.read(source);'));
  }

  Future<void> test_ignores_generated_files() async {
    await expectCleanIn(generatedFile, inWidgetBuild('ref.read(source);'));
  }

  Future<void> test_reports_read_in_a_map_callback() => expectReportOnName(
    uiFile,
    inWidgetBuild('[1].map((x) => ref.read(source));'),
    'ref.read(source));',
    'read',
  );

  Future<void> test_reports_read_in_a_local_function_called_in_build() =>
      expectReportOnName(
        uiFile,
        inWidgetBuild('int total() => ref.read(source);\n    total();'),
        'ref.read(source);',
        'read',
      );
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedRefReadInBuildTest);
  });
}
