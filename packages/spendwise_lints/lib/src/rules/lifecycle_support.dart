import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/type.dart';

const buildMethodName = 'build';
const initStateName = 'initState';
const disposeName = 'dispose';
const _stateClassName = 'State';
const _buildContextName = 'BuildContext';
const _builderSuffix = 'builder';
const _mountedName = 'mounted';

const disposableTypes = {
  'TextEditingController',
  'ScrollController',
  'PageController',
  'TabController',
  'AnimationController',
  'FocusNode',
  'FocusScopeNode',
  'Timer',
  'StreamSubscription',
};

bool isStateClass(ClassDeclaration node) {
  final element = node.declaredFragment?.element;
  if (element == null) return false;
  return element.allSupertypes.any(
    (type) => type.element.name == _stateClassName,
  );
}

bool _isBuilderArgument(FunctionExpression function) {
  final parent = function.parent;
  if (parent is! NamedArgument) return false;
  return parent.name.lexeme.toLowerCase().endsWith(_builderSuffix);
}

bool isBuildPhase(AstNode node) {
  for (var parent = node.parent; parent != null; parent = parent.parent) {
    if (parent is MethodDeclaration) {
      return parent.name.lexeme == buildMethodName;
    }
    if (parent is FunctionDeclaration) return false;
    if (parent is FunctionExpression && !_isBuilderArgument(parent)) {
      return false;
    }
  }
  return false;
}

bool isDirectlyIn(AstNode node, String methodName) {
  for (var parent = node.parent; parent != null; parent = parent.parent) {
    if (parent is MethodDeclaration) return parent.name.lexeme == methodName;
    if (parent is FunctionDeclaration || parent is FunctionExpression) {
      return false;
    }
  }
  return false;
}

bool isBuildContextType(DartType? type) {
  if (type is! InterfaceType) return false;
  if (type.element.name == _buildContextName) return true;
  return type.allSupertypes.any(
    (supertype) => supertype.element.name == _buildContextName,
  );
}

String? typeName(DartType? type) =>
    type is InterfaceType ? type.element.name : null;

bool isMountedCheck(Expression expression) => switch (expression) {
  SimpleIdentifier() => expression.name == _mountedName,
  PrefixedIdentifier() => expression.identifier.name == _mountedName,
  PropertyAccess() => expression.propertyName.name == _mountedName,
  ParenthesizedExpression() => isMountedCheck(expression.expression),
  _ => false,
};

List<MethodInvocation> callsIn(AstNode root, Set<String> names) {
  final collector = _InvocationCollector(names);
  root.accept(collector);
  return collector.found;
}

List<MethodInvocation> callsInMethod(
  ClassDeclaration node,
  String methodName,
  Set<String> names,
) {
  final collector = _MethodCallCollector(methodName, names);
  node.accept(collector);
  return collector.found;
}

class _InvocationCollector extends RecursiveAstVisitor<void> {
  _InvocationCollector(this.names);

  final Set<String> names;
  final found = <MethodInvocation>[];

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (names.contains(node.methodName.name)) found.add(node);
    super.visitMethodInvocation(node);
  }
}

class _MethodCallCollector extends RecursiveAstVisitor<void> {
  _MethodCallCollector(this.methodName, this.names);

  final String methodName;
  final Set<String> names;
  final found = <MethodInvocation>[];

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final matches = names.contains(node.methodName.name);
    if (matches && isDirectlyOrNestedIn(node, methodName)) found.add(node);
    super.visitMethodInvocation(node);
  }
}

bool isDirectlyOrNestedIn(AstNode node, String methodName) =>
    node.thisOrAncestorOfType<MethodDeclaration>()?.name.lexeme == methodName;
