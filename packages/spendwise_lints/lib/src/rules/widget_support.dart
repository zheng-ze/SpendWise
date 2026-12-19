import 'package:analyzer/dart/element/type.dart';

const _widgetName = 'Widget';

/// True for `Widget` and for any class that extends or implements it.
bool isWidgetType(DartType? type) {
  if (type is! InterfaceType) return false;
  if (type.element.name == _widgetName) return true;
  return type.allSupertypes.any((type) => type.element.name == _widgetName);
}
