import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';

const _widgetName = 'Widget';

bool isWidgetType(DartType? type) => hasSupertypeNamed(type, _widgetName);

bool hasSupertypeNamed(DartType? type, String name) {
  if (type is! InterfaceType) return false;
  if (type.element.name == name) return true;
  return type.allSupertypes.any((supertype) => supertype.element.name == name);
}

String? createdClassName(InstanceCreationExpression node) =>
    node.constructorName.type.element?.name;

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
