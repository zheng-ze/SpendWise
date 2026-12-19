import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/element/type.dart';

const _widgetName = 'Widget';

/// True for `Widget` and for any class that extends or implements it.
bool isWidgetType(DartType? type) {
  if (type is! InterfaceType) return false;
  if (type.element.name == _widgetName) return true;
  return type.allSupertypes.any((type) => type.element.name == _widgetName);
}

/// The class a constructor call creates, or null when it does not resolve.
String? createdClassName(InstanceCreationExpression node) =>
    node.constructorName.type.element?.name;
