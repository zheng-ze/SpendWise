import 'enum_rule_base.dart';

export 'enum_rule_base.dart' show generatedFile, testFile, uiFile;

/// Stand-ins for Flutter's widgets, since the rules match types by name.
const widgetClasses = '''
class Widget {}
class Text extends Widget {}
enum Axis { horizontal, vertical }
class ListView extends Widget {
  ListView({List<Widget> children = const [], Axis? scrollDirection});
  ListView.builder({int? itemCount, Widget Function(Object, int)? itemBuilder});
}
class SingleChildScrollView extends Widget {
  SingleChildScrollView({Widget? child, Axis? scrollDirection});
}
class CustomScrollView extends Widget {
  CustomScrollView({List<Widget> slivers = const []});
}
''';

abstract class WidgetRuleTest extends EnumRuleTest {
  /// Expects one report on the last [snippet] in [source], past [widgetClasses].
  Future<void> expectReportOnLast(
    String path,
    String source,
    String snippet,
  ) async {
    newFile(path, source);
    await assertDiagnosticsInFile(path, [
      lint(source.lastIndexOf(snippet), snippet.length),
    ]);
  }
}
