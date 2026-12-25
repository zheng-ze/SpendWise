import 'path_rule_base.dart';

export 'path_rule_base.dart';

const collectionStubs = '''
extension IterableStubs<T> on Iterable<T> {
  T get last => throw Object();
  T get single => throw Object();
  T reduce(T Function(T, T) combine) => throw Object();
  T? get firstOrNull => null;
  T? get lastOrNull => null;
  T? get singleOrNull => null;
}
extension ListStubs<T> on List<T> {
  void sort([int Function(T, T)? compare]) {}
  T removeAt(int index) => throw Object();
}
''';

abstract class TypeRuleTest extends PathRuleTest {
  @override
  String get preamble => collectionStubs;
}
