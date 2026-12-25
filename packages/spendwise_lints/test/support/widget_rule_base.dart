import 'package:analyzer/error/error.dart';
import 'package:test/test.dart' show expect;

import 'enum_rule_base.dart';

export 'enum_rule_base.dart' show generatedFile, outsideFile, testFile, uiFile;

const widgetClasses = '''
class Widget {}
class Text extends Widget {}
enum Axis { horizontal, vertical }
class ListView extends Widget {
  ListView({List<Widget> children = const [], Axis? scrollDirection});
  ListView.builder({int? itemCount, Widget Function(Object, int)? itemBuilder});
  ListView.separated({int? itemCount, Widget Function(Object, int)? itemBuilder, Widget Function(Object, int)? separatorBuilder});
}
class GridView extends Widget {
  GridView({List<Widget> children = const [], Axis? scrollDirection});
}
class ReorderableListView extends Widget {
  ReorderableListView({List<Widget> children = const [], Axis? scrollDirection});
}
class Holder extends Widget {
  Holder({Object? builder});
}
class Tappable extends Widget {
  Tappable({void Function()? onTap, Widget? child});
}
class Padded extends Widget {
  Padded({Widget? child});
}
class SliverChildBuilderDelegate {
  SliverChildBuilderDelegate(Widget Function(Object, int) builder, {int? childCount});
}
enum Kind { a, b }
class Other extends Widget {
  Other({Widget? child, List<Widget> children = const []});
}
class SingleChildScrollView extends Widget {
  SingleChildScrollView({Widget? child, Axis? scrollDirection});
}
extension IndexedList<T> on List<T> {
  Iterable<(int, T)> get indexed => [];
  List<R> mapIndexed<R>(R Function(int, T) convert) => [];
}
class UniqueKey {}
class GlobalKey {}
class ValueKey {
  ValueKey(Object value);
}
class Key {
  Key(Object value);
}
class ObjectKey {
  ObjectKey(Object value);
}
class PageStorageKey {
  PageStorageKey(Object value);
}
class Image extends Widget {
  Image({Object? image});
  Image.network(String url, {int? cacheWidth, int? cacheHeight, Object? errorBuilder});
  Image.asset(String name, {int? cacheWidth, int? cacheHeight});
  Image.file(Object file, {int? cacheWidth, int? cacheHeight});
  Image.memory(Object bytes, {int? cacheWidth, int? cacheHeight});
}
class Keyed extends Widget {
  Keyed({Object? key});
}
class Container extends Widget {
  Container({Widget? child, Object? color, Object? decoration, Object? foregroundDecoration, Object? padding, Object? transform});
}
class Column extends Widget {
  Column({List<Widget> children = const []});
}
class CustomScrollView extends Widget {
  CustomScrollView({List<Widget> slivers = const [], Axis? scrollDirection});
}
''';

abstract class WidgetRuleTest extends EnumRuleTest {
  Future<void> expectLintAmongErrorsIn(
    String path,
    String source,
    String snippet,
  ) async {
    newFile(path, source);
    final resolved = await resolveFile(convertPath(path));
    final lints = [
      for (final found in resolved.diagnostics)
        if (found.diagnosticCode is LintCode) (found.offset, found.length),
    ];
    expect(lints, [(source.lastIndexOf(snippet), snippet.length)]);
  }

  Future<void> expectReportsIn(
    String path,
    String preamble,
    String body,
    List<String> snippets,
  ) async {
    final source = '$preamble\n$body';
    newFile(path, source);
    var from = preamble.length;
    int next(String snippet) {
      final word = RegExp('\\b${RegExp.escape(snippet)}\\b');
      final offset = source.indexOf(word, from);
      from = offset + snippet.length;
      return offset;
    }

    final expected = [
      for (final snippet in snippets) lint(next(snippet), snippet.length),
    ];
    await assertDiagnosticsInFile(path, expected);
  }
}
