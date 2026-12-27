import 'package:spendwise_lints/src/rules/banned_ref_watch_outside_build.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/riverpod_rule_base.dart';

const _iterableAny = '''
extension Predicates<T> on Iterable<T> {
  bool any(bool Function(T) test) => true;
  bool every(bool Function(T) test) => true;
}
extension Mapping<K, V> on Map<K, V> {
  Map<K, V> map(MapEntry<K, V> Function(K, V) convert) => this;
}
''';

@reflectiveTest
class BannedRefWatchOutsideBuildTest extends RiverpodRuleTest {
  @override
  BannedRefWatchOutsideBuild createRule() => BannedRefWatchOutsideBuild();

  String withMember(String member) =>
      '''
$riverpodClasses
final source = Provider<int>((Ref ref) => 0);
$member
''';

  String inWidgetBuild(String body) => withMember('''
class Screen {
  Widget build(BuildContext context, WidgetRef ref) {
    $body
    return Widget();
  }
}''');

  String inNotifier(String members) => withMember('''
class Owner extends Counter {
  $members
}''');

  Future<void> test_reports_watch_in_a_widget_callback() async {
    await expectReportOnName(
      uiFile,
      inWidgetBuild(
        'Button(onPressed: () {\n      ref.watch(source);\n    });',
      ),
      'ref.watch(source);',
      'watch',
    );
  }

  Future<void> test_reports_listen_in_a_widget_callback() async {
    await expectReportOnName(
      uiFile,
      inWidgetBuild(
        'Button(onPressed: () {\n      ref.listen(source, (a, b) {});\n    });',
      ),
      'ref.listen(source, (a, b) {});',
      'listen',
    );
  }

  Future<void> test_reports_watch_in_a_notifier_method() async {
    await expectReportOnName(
      uiFile,
      inNotifier('void refresh() {\n    ref.watch(source);\n  }'),
      'ref.watch(source);',
      'watch',
    );
  }

  Future<void> test_reports_listen_in_a_notifier_method() async {
    await expectReportOnName(
      uiFile,
      inNotifier('void refresh() {\n    ref.listen(source, (a, b) {});\n  }'),
      'ref.listen(source, (a, b) {});',
      'listen',
    );
  }

  Future<void> test_reports_watch_in_a_top_level_function() async {
    await expectReportOnName(
      uiFile,
      withMember('void helper(WidgetRef ref) {\n  ref.watch(source);\n}'),
      'ref.watch(source);',
      'watch',
    );
  }

  Future<void> test_reports_watch_in_a_provider_on_dispose_callback() async {
    await expectReportOnName(
      uiFile,
      withMember('''
final holder = Provider<int>((Ref ref) {
  ref.onDispose(() {
    ref.watch(source);
  });
  return 0;
});'''),
      'ref.watch(source);',
      'watch',
    );
  }

  Future<void> test_reports_watch_in_an_init_state_style_method() async {
    await expectReportOnName(
      uiFile,
      withMember('''
class State {
  late WidgetRef ref;
  void initState() {
    ref.watch(source);
  }
}'''),
      'ref.watch(source);',
      'watch',
    );
  }

  Future<void> test_allows_watch_and_listen_in_a_widget_build() async {
    await expectCleanIn(
      uiFile,
      inWidgetBuild('ref.watch(source);\n    ref.listen(source, (a, b) {});'),
    );
  }

  Future<void> test_allows_watch_in_notifier_build() async {
    await expectCleanIn(
      uiFile,
      withMember('''
class Owner extends Counter {
  int build() {
    ref.listen(source, (a, b) {});
    return ref.watch(source);
  }
}'''),
    );
  }

  Future<void> test_allows_watch_in_every_provider_create_callback() async {
    for (final name in providerNames) {
      final path = '$checkedPackageRoot/app/lib/ui/create_$name.dart';
      final create = name.contains('Notifier') || name.contains('Change')
          ? '() => Counter()'
          : '(Ref ref) { ref.watch(source); return 0; }';
      await expectCleanIn(path, withMember('final p = $name($create);'));
    }
  }

  Future<void>
  test_allows_watch_in_auto_dispose_and_family_create_callbacks() async {
    await expectCleanIn(
      uiFile,
      withMember(
        '''
final a = Provider.autoDispose<int>((Ref ref) => ref.watch(source));
final b = Provider.family<int, int>((Ref ref, int x) => ref.watch(source));
final c = Provider.autoDispose.family<int, int>((Ref ref, int x) => ref.watch(source));''',
      ),
    );
  }

  Future<void> test_allows_watch_in_a_builder_callback_inside_build() async {
    await expectCleanIn(
      uiFile,
      inWidgetBuild('''
Builder(builder: (BuildContext inner) {
      ref.watch(source);
      return Widget();
    });'''),
    );
  }

  Future<void> test_allows_watch_in_a_build_named_closure_inside_build() async {
    await expectCleanIn(
      uiFile,
      inWidgetBuild('''
Builder(build: (BuildContext inner) {
      ref.watch(source);
      return Widget();
    });'''),
    );
  }

  Future<void>
  test_allows_watch_in_a_builder_closure_that_receives_a_ref() async {
    await expectCleanIn(
      uiFile,
      withMember('''
final card = Builder(builder: (BuildContext context, WidgetRef ref) {
  ref.watch(source);
  return Widget();
});'''),
    );
  }

  Future<void> test_reports_watch_in_a_builder_closure_without_a_ref() async {
    await expectReportOnName(
      uiFile,
      withMember('''
void helper(WidgetRef ref) {
  Builder(builder: (BuildContext context) {
    ref.watch(source);
    return Widget();
  });
}'''),
      'ref.watch(source);',
      'watch',
    );
  }

  String get tileClass =>
      'class Tile extends Widget {\n  Tile({Object? itemBuilder, Object? builderHint});\n}';

  Future<void> test_allows_watch_in_a_camel_case_builder_inside_build() async {
    await expectCleanIn(
      uiFile,
      withMember('''
$tileClass
class Screen {
  Widget build(BuildContext context, WidgetRef ref) {
    Tile(itemBuilder: () {
      ref.watch(source);
    });
    return Widget();
  }
}'''),
    );
  }

  Future<void>
  test_reports_watch_in_a_closure_whose_name_only_starts_with_builder() async {
    await expectReportOnName(
      uiFile,
      withMember('''
$tileClass
class Screen {
  Widget build(BuildContext context, WidgetRef ref) {
    Tile(builderHint: () {
      ref.watch(source);
    });
    return Widget();
  }
}'''),
      'ref.watch(source);',
      'watch',
    );
  }

  String get twoArgumentProviderSource => '''
class Ref {
  T watch<T>(Provider<T> provider) => throw 0;
}
class Provider<T> {
  Provider(Object? first, Object? second);
}
final source = Provider<int>(0, 0);
''';

  Future<void>
  test_reports_watch_in_a_closure_that_is_not_the_first_provider_argument() async {
    await expectReportOnName(
      uiFile,
      '''
$twoArgumentProviderSource
final late = Provider<int>(0, (Ref ref) => ref.watch(source));
''',
      'ref.watch(source)',
      'watch',
    );
  }

  Future<void>
  test_allows_watch_in_the_first_provider_argument_when_there_are_two() async {
    await expectCleanIn(uiFile, '''
$twoArgumentProviderSource
final early = Provider<int>((Ref ref) => ref.watch(source), 0);
''');
  }

  Future<void> test_allows_watch_in_a_provider_override() async {
    await expectCleanIn(
      uiFile,
      withMember('''
List<Object?> bindings() {
  return [
    source.overrideWith((Ref ref) {
      ref.listen(source, (a, b) {});
      return ref.watch(source);
    }),
  ];
}'''),
    );
  }

  Future<void> test_allows_watch_in_a_family_override() async {
    await expectCleanIn(
      uiFile,
      withMember('''
class SourceFamily extends ProviderOrFamily {
  Object? overrideWith(Object? Function(Ref ref, int a) create) => null;
}
final binding = SourceFamily().overrideWith((Ref ref, int a) {
  return ref.watch(source);
});'''),
    );
  }

  Future<void> test_reports_watch_in_override_with_on_an_unrelated_class() =>
      expectReportOnName(
        uiFile,
        withMember('''
class Theme {
  Object? overrideWith(Object? Function(Ref ref) create) => null;
}
final themed = Theme().overrideWith((Ref ref) => ref.watch(source));'''),
        'ref.watch(source));',
        'watch',
      );

  Future<void> test_reports_watch_in_a_callback_inside_a_provider_override() =>
      expectReportOnName(
        uiFile,
        withMember('''
final binding = source.overrideWith((Ref ref) {
  ref.onDispose(() {
    ref.watch(source);
  });
  return 0;
});'''),
        'ref.watch(source);',
        'watch',
      );

  Future<void> test_allows_listen_manual_everywhere() async {
    await expectCleanIn(
      uiFile,
      withMember('''
void helper(WidgetRef ref) {
  ref.listenManual(source, (a, b) {});
}
class Owner extends Counter {
  void refresh() {
    ref.listenManual(source, (a, b) {});
  }
}'''),
    );
  }

  Future<void> test_allows_read_everywhere() async {
    await expectCleanIn(
      uiFile,
      inNotifier('void refresh() {\n    ref.read(source);\n  }'),
    );
  }

  Future<void> test_ignores_watch_on_a_type_that_is_not_a_ref() async {
    await expectCleanIn(
      uiFile,
      withMember('''
class Cache {
  int watch(int key) => key;
  void listen(int key) {}
}
void helper(Cache cache) {
  cache.watch(1);
  cache.listen(2);
}'''),
    );
  }

  Future<void> test_ignores_test_files() async {
    await expectCleanIn(
      testFile,
      withMember('void helper(WidgetRef ref) {\n  ref.watch(source);\n}'),
    );
  }

  Future<void> test_ignores_generated_files() async {
    await expectCleanIn(
      generatedFile,
      withMember('void helper(WidgetRef ref) {\n  ref.watch(source);\n}'),
    );
  }

  static const _synchronousWatches = [
    '[1].map((x) => ref.watch(source)).toList();',
    '[1].where((x) => ref.watch(source) > x).length;',
    '[1].expand((x) => [ref.watch(source)]).toList();',
    '([1].map((x) => ref.watch(source))).where((x) => x > 0).toList();',
    'final values = [1].map((x) => ref.watch(source));\n    values.toList();',
    'final values = [1].map((x) => ref.watch(source));\n    values.length;',
    'final all = [...[1].map((x) => ref.watch(source))];',
    'for (final _ in [1].map((x) => ref.watch(source))) {}',
    'List.of([1].map((x) => ref.watch(source)));',
    '<int>[].addAll([1].map((x) => ref.watch(source)));',
    '<int, int>{1: 2}.map((k, v) => MapEntry(k, ref.watch(source)));',
    '[1].any((x) => ref.watch(source) > x);',
    '[1].every((x) => ref.watch(source) > x);',
    '[1].fold(0, (a, b) => a + ref.watch(source));',
    '[1].forEach((x) {\n      ref.watch(source);\n    });',
    'int total() => ref.watch(source);\n    total();',
    'int row(int x) => ref.watch(source);\n    [1].map(row).toList();',
  ];

  Future<void> test_allows_watch_in_code_that_runs_during_build() async {
    for (final (index, body) in _synchronousWatches.indexed) {
      final path = uiFile.replaceFirst('.dart', '_$index.dart');
      await expectCleanIn(path, '$_iterableAny\n${inWidgetBuild(body)}');
    }
  }

  Future<void> test_reports_watch_in_a_local_function_run_later() =>
      expectReportOnName(
        uiFile,
        inWidgetBuild(
          'void later() {\n      ref.watch(source);\n    }\n'
          '    Button(onPressed: later);',
        ),
        'ref.watch(source);',
        'watch',
      );

  Future<void> test_reports_watch_in_a_map_inside_a_callback() =>
      expectReportOnName(
        uiFile,
        inWidgetBuild(
          'Button(onPressed: () {\n'
          '      [1].map((x) => ref.watch(source));\n    });',
        ),
        'ref.watch(source));',
        'watch',
      );

  Future<void> test_reports_watch_in_a_lazy_map_kept_in_a_local() =>
      expectReportOnName(
        uiFile,
        inWidgetBuild(
          'final values = [1].map((x) => ref.watch(source));\n'
          '    Button(onPressed: () { values.toList(); });',
        ),
        'ref.watch(source));',
        'watch',
      );
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedRefWatchOutsideBuildTest);
  });
}
