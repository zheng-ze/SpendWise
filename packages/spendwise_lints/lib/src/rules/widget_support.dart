import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/element/type.dart';

const _widgetName = 'Widget';

/// True for `Widget` and for any class that extends or implements it.
bool isWidgetType(DartType? type) {
  if (type is! InterfaceType) return false;
  if (type.element.name == _widgetName) return true;
  return type.allSupertypes.any((type) => type.element.name == _widgetName);
}

/// The argument named [name], or null when the call does not pass it.
Expression? namedArgumentOf(ArgumentList arguments, String name) {
  for (final argument in arguments.arguments) {
    if (argument is NamedArgument && argument.name.lexeme == name) {
      return argument.argumentExpression;
    }
  }
  return null;
}

/// The class a constructor call creates, or null when it does not resolve.
String? createdClassName(InstanceCreationExpression node) =>
    node.constructorName.type.element?.name;

const _libSegment = '/lib/';
const _generatedSuffix = '.g.dart';

/// Production code only: test helpers are not part of the shipped widget tree.
bool isProductionFile(String path) =>
    path.contains(_libSegment) && !path.endsWith(_generatedSuffix);
