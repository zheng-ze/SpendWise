import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:spendwise_lints/src/rules/ast_support.dart';
import 'package:spendwise_lints/src/rules/creation_support.dart';
import 'package:spendwise_lints/src/rules/type_support.dart';

const _widgetName = 'Widget';
const _directionArgument = 'scrollDirection';
const _horizontal = 'horizontal';
const _indexedView = 'indexed';
const Set<String> _mapViews = {'entries', 'keys', 'values'};
const Set<String> _readOnlyListMembers = {
  _indexedView,
  'length',
  'isEmpty',
  'isNotEmpty',
  'first',
  'last',
};
const _sizeKeepingCalls = {
  'map',
  'mapIndexed',
  'where',
  'take',
  'skip',
  'toList',
  'toSet',
  'asMap',
};

bool isWidgetType(DartType? type) => hasSupertypeNamed(type, _widgetName);

bool isBuilderFunction(FunctionExpression function) {
  final type = function.staticType;
  if (type is! FunctionType) return false;
  final result = type.returnType;
  if (isWidgetType(result)) return true;
  if (result is! InterfaceType) return false;
  return result.typeArguments.any(isWidgetType);
}

bool isHorizontal(Creation creation) {
  final axis = namedArgumentOf(creation.arguments, _directionArgument);
  return memberName(axis) == _horizontal;
}

Expression? finalLocalInitializer(Expression expression) {
  if (expression is! SimpleIdentifier) return null;
  final element = expression.element;
  if (element is! LocalVariableElement) return null;
  if (!element.isFinal && !element.isConst) return null;
  return declarationIn(_memberOf(expression), element)?.initializer;
}

bool isDynamicChildren(Expression children) => !_isFixedSize(children, {});

bool _isFixedSize(Expression source, Set<Element> visited) => switch (source) {
  ListLiteral() => source.elements.every((e) => _isBounded(e, visited)),
  SetOrMapLiteral() => source.elements.every((e) => _isBounded(e, visited)),
  ParenthesizedExpression() => _isFixedSize(source.expression, visited),
  ConditionalExpression() =>
    _isFixedSize(source.thenExpression, visited) &&
        _isFixedSize(source.elseExpression, visited),
  MethodInvocation() => _isFixedCall(source, visited),
  _ => _isFixedReference(source, visited),
};

bool _isFixedCall(MethodInvocation call, Set<Element> visited) {
  final target = call.realTarget;
  if (target == null) return false;
  if (!_sizeKeepingCalls.contains(call.methodName.name)) return false;
  return _isFixedSize(target, visited);
}

bool _isFixedReference(Expression source, Set<Element> visited) {
  final element = _elementOf(source);
  if (element is GetterElement && element.variable.isConst) return true;
  if (element is LocalVariableElement) {
    return _isFixedLocal(source, element, visited);
  }
  final name = memberName(source);
  if (name != _indexedView && !_mapViews.contains(name)) return false;
  final target = switch (source) {
    PrefixedIdentifier() => source.prefix,
    PropertyAccess() => source.realTarget,
    _ => null,
  };
  return target != null && _isFixedSize(target, visited);
}

bool _isFixedLocal(
  Expression source,
  LocalVariableElement element,
  Set<Element> visited,
) {
  if (element.isConst) return true;
  final initializer = finalLocalInitializer(source);
  if (initializer == null || !visited.add(element)) return false;
  final uses = _MutationFinder(element);
  _memberOf(source).accept(uses);
  final fixed = !uses.found && _isFixedSize(initializer, visited);
  visited.remove(element);
  return fixed;
}

bool _isBounded(CollectionElement element, Set<Element> visited) {
  if (element is SpreadElement) {
    return _isFixedSize(element.expression, visited);
  }
  if (element is IfElement) {
    return _isBounded(element.thenElement, visited) &&
        _isBoundedElse(element.elseElement, visited);
  }
  return element is! ForElement || _isBoundedFor(element, visited);
}

bool _isBoundedElse(CollectionElement? element, Set<Element> visited) =>
    element == null || _isBounded(element, visited);

bool _isBoundedFor(ForElement element, Set<Element> visited) {
  final parts = element.forLoopParts;
  if (parts is! ForEachParts) return false;
  return _isFixedSize(parts.iterable, visited) &&
      _isBounded(element.body, visited);
}

Element? _elementOf(Expression expression) => switch (expression) {
  SimpleIdentifier() => expression.element,
  PrefixedIdentifier() => expression.identifier.element,
  PropertyAccess() => expression.propertyName.element,
  DotShorthandPropertyAccess() => expression.propertyName.element,
  _ => null,
};

AstNode _memberOf(AstNode node) =>
    node.thisOrAncestorMatching(_isMember) ?? node;

bool _isMember(AstNode node) =>
    node is MethodDeclaration ||
    node is ConstructorDeclaration ||
    node is CompilationUnit ||
    node is FunctionDeclaration && node.parent is CompilationUnit;

bool _isReadOnlyUse(SimpleIdentifier use) => switch (use.parent) {
  final NamedArgument argument => _isWidgetArgument(argument),
  SpreadElement() || ForEachParts() => true,
  PrefixedIdentifier(:final identifier) => _readOnlyListMembers.contains(
    identifier.name,
  ),
  _ => false,
};

bool _isWidgetArgument(NamedArgument argument) =>
    isWidgetType(creationOf(argument.parent?.parent)?.type);

class _MutationFinder extends RecursiveAstVisitor<void> {
  _MutationFinder(this.target);

  final Element target;
  bool found = false;

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (node.element == target && !_isReadOnlyUse(node)) found = true;
  }
}
