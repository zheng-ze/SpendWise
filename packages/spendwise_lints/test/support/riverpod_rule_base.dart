import 'lifecycle_rule_base.dart';
import 'package_root.dart';

export 'lifecycle_rule_base.dart';

const projectFile = '$checkedPackageRoot/app/lib/ui/sample.dart';
const bootFile = '$checkedPackageRoot/app/lib/boot/providers.dart';

const providerNames = [
  'Provider',
  'FutureProvider',
  'StreamProvider',
  'NotifierProvider',
  'AsyncNotifierProvider',
  'StreamNotifierProvider',
  'StateProvider',
  'StateNotifierProvider',
  'ChangeNotifierProvider',
];

const _notifierLike = {
  'NotifierProvider',
  'AsyncNotifierProvider',
  'StreamNotifierProvider',
  'StateNotifierProvider',
  'ChangeNotifierProvider',
};

String _providerFake(String name) {
  final notifierLike = _notifierLike.contains(name);
  final params = notifierLike ? 'N, S' : 'T';
  final familyParams = notifierLike ? 'N, S, A' : 'T, A';
  final value = notifierLike ? 'S' : 'T';
  final create = notifierLike
      ? 'Object? Function()'
      : 'Object? Function(Ref ref)';
  final notifier = switch (name) {
    _ when notifierLike => 'N',
    'StateProvider' => 'StateController<T>',
    _ => 'Object?',
  };
  return '''
class $name<$params> extends ProviderBase<$value> {
  $name($create create, {bool isAutoDispose = false});
  ProviderBase<$notifier> get notifier => throw 0;
  static const autoDispose = ${name}AutoDispose();
  static const family = ${name}Family();
}
class ${name}AutoDispose {
  const ${name}AutoDispose();
  $name<$params> call<$params>($create create) => throw 0;
  ${name}Both get family => throw 0;
}
class ${name}Family {
  const ${name}Family();
  $name<$params> call<$familyParams>(Object? create, {bool isAutoDispose = false}) => throw 0;
  ${name}Both get autoDispose => throw 0;
}
class ${name}Both {
  $name<$params> call<$familyParams>(Object? create) => throw 0;
}
''';
}

List<String> providerForms(String name) {
  final notifierLike = _notifierLike.contains(name);
  final targs = notifierLike ? 'Counter, int' : 'int';
  final create = notifierLike ? '() => Counter()' : '(Ref ref) => 0';
  final familyCreate = notifierLike
      ? '() => Counter()'
      : '(Ref ref, int a) => 0';
  return [
    '$name($create)',
    '$name<$targs>($create)',
    '$name.autoDispose<$targs>($create)',
    '$name.family<$targs, int>($familyCreate)',
    '$name.autoDispose.family<$targs, int>($familyCreate)',
    '$name.family.autoDispose<$targs, int>($familyCreate)',
  ];
}

final riverpodClasses =
    '''
class Widget {}
class BuildContext {}
class ProviderBase<T> {
  ProviderBase<Object?> get notifier => throw 0;
  ProviderBase<Object?> get future => throw 0;
}
mixin RefMethods {
  T watch<T>(ProviderBase<T> provider) => throw 0;
  T read<T>(ProviderBase<T> provider) => throw 0;
  void listen<T>(ProviderBase<T> provider, void Function(T?, T) listener) {}
  void listenManual<T>(ProviderBase<T> provider, void Function(T?, T) listener) {}
  void onDispose(void Function() callback) {}
}
class Ref with RefMethods {}
class WidgetRef with RefMethods {}
class AsyncValue<T> {
  T? get value => null;
  T get requireValue => throw 0;
  bool get hasValue => true;
}
class AsyncData<T> extends AsyncValue<T> {}
class StateController<S> {
  StateController(this.state);
  S state;
}
abstract class Notifier<S> {
  S get state => throw 0;
  set state(S value) {}
  Ref get ref => throw 0;
  S build();
}
abstract class AsyncNotifier<S> {
  AsyncValue<S> get state => throw 0;
  set state(AsyncValue<S> value) {}
  Ref get ref => throw 0;
  Future<S> build();
}
class Counter extends Notifier<int> {
  int build() => 0;
}
class Builder extends Widget {
  Builder({Object? builder, Object? build});
}
class Button extends Widget {
  Button({void Function()? onPressed});
}
${providerNames.map(_providerFake).join()}
''';

abstract class RiverpodRuleTest extends LifecycleRuleTest {
  Future<void> expectReportsAt(
    String path,
    String source,
    List<String> snippets,
  ) async {
    newFile(path, source);
    final lints = [
      for (final snippet in snippets)
        lint(source.indexOf(snippet), snippet.length),
    ];
    await assertDiagnosticsInFile(path, lints);
  }
}
