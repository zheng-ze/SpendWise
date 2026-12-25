import 'enum_rule_base.dart';

export 'enum_rule_base.dart'
    show domainFile, generatedFile, mappersFile, outsideFile, testFile, uiFile;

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

abstract class TypeRuleTest extends EnumRuleTest {
  @override
  Future<void> expectReportIn(
    String path,
    String source,
    String snippet, {
    bool last = false,
  }) async {
    newFile(path, '$collectionStubs$source');
    final index = last ? source.lastIndexOf(snippet) : source.indexOf(snippet);
    await assertDiagnosticsInFile(path, [
      lint(collectionStubs.length + index, snippet.length),
    ]);
  }

  @override
  Future<void> expectCleanIn(String path, String source) async {
    newFile(path, '$collectionStubs$source');
    await assertNoDiagnosticsInFile(path);
  }
}
