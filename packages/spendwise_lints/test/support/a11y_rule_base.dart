export 'enum_rule_base.dart' show generatedFile, outsideFile, testFile, uiFile;

const formatFile = '/home/pkg/app/lib/ui/format/sample.dart';
const nonUiAppFile = '/home/pkg/app/lib/boot/sample.dart';

const a11yClasses = '''
class Widget {}
class Text extends Widget {
  Text(String data, {int? maxLines, Object? overflow});
  Text.rich(Object span, {int? maxLines, Object? overflow});
}
class Icon extends Widget {
  Icon(Object icon, {String? semanticLabel});
}
class Image extends Widget {
  Image.asset(String name, {String? semanticLabel});
}
class Semantics extends Widget {
  Semantics({Widget? child, String? label, bool? button});
}
class Tooltip extends Widget {
  Tooltip({Widget? child, String? message});
}
class Row extends Widget {
  Row({List<Widget> children = const []});
}
class Builder extends Widget {
  Builder({required Widget Function(Object) builder});
}
class Padding extends Widget {
  Padding({Widget? child});
}
class GestureDetector extends Widget {
  GestureDetector({Widget? child, void Function()? onTap, void Function()? onLongPress, void Function()? onDoubleTap});
}
class InkWell extends Widget {
  InkWell({Widget? child, void Function()? onTap});
}
class InkResponse extends Widget {
  InkResponse({Widget? child, void Function()? onTap});
}
class IconButton extends Widget {
  IconButton({Widget? icon, void Function()? onPressed, String? tooltip});
  IconButton.filled({Widget? icon, void Function()? onPressed, String? tooltip});
}
class OverlayEntry {
  OverlayEntry({required Widget Function(Object) builder});
  void remove() {}
}
class ElevatedButton extends Widget {
  ElevatedButton({Widget? child, void Function()? onPressed});
}
class OutlinedButton extends Widget {
  OutlinedButton({Widget? child, void Function()? onPressed});
}
class FilledButton extends Widget {
  FilledButton({Widget? child, void Function()? onPressed});
}
void show(Object? value) {}
class TextButton extends Widget {
  TextButton({Widget? child, void Function()? onPressed});
}
''';
