import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/element/element.dart';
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

/// True for a list that is not a literal, or a literal that spreads or loops
/// over a collection whose size is not fixed at compile time.
bool isDynamicChildren(Expression children) {
  if (children is! ListLiteral) return true;
  return children.elements.any(_isUnboundedElement);
}

bool _isUnboundedElement(CollectionElement element) {
  if (element is SpreadElement) return true;
  if (element is! ForElement) return false;
  final parts = element.forLoopParts;
  if (parts is! ForEachParts) return true;
  return !_hasFixedSize(parts.iterable);
}

/// True for a list literal or a top-level `const` variable, optionally read
/// through `.indexed`.
bool _hasFixedSize(Expression iterable) {
  final source = switch (iterable) {
    PrefixedIdentifier(identifier: SimpleIdentifier(name: 'indexed')) =>
      iterable.prefix,
    PropertyAccess(propertyName: SimpleIdentifier(name: 'indexed')) =>
      iterable.target,
    _ => iterable,
  };
  if (source is ListLiteral) return true;
  if (source is! SimpleIdentifier) return false;
  final element = source.element;
  return element is GetterElement && element.variable.isConst;
}
