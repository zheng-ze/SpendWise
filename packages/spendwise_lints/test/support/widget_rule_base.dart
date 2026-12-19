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
extension IndexedList<T> on List<T> {
  Iterable<(int, T)> get indexed => [];
}
class UniqueKey {}
class GlobalKey {}
class ValueKey {
  ValueKey(Object value);
}
class Image extends Widget {
  Image({Object? image});
  Image.network(String url, {int? cacheWidth, int? cacheHeight, Object? errorBuilder});
  Image.asset(String name, {int? cacheWidth, int? cacheHeight});
}
class Keyed extends Widget {
  Keyed({Object? key});
}
class Container extends Widget {
  Container({Widget? child, Object? color, Object? decoration, Object? padding, Object? transform});
}
class Column extends Widget {
  Column({List<Widget> children = const []});
}
class CustomScrollView extends Widget {
  CustomScrollView({List<Widget> slivers = const []});
}
''';

abstract class WidgetRuleTest extends EnumRuleTest {}
