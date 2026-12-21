import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:spendwise_lints/src/rules/widget_support.dart';

const initStateName = 'initState';
const disposeName = 'dispose';
const setStateName = 'setState';
const listenName = 'listen';
const buildName = 'build';
const _stateClassName = 'State';
const _buildContextName = 'BuildContext';
const _builderSuffix = 'builder';
const _mountedName = 'mounted';
const _navigatorName = 'Navigator';
const _navigatorStateName = 'NavigatorState';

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
  return element != null &&
      hasSupertypeNamed(element.thisType, _stateClassName);
}

bool isBuildContextType(DartType? type) =>
    hasSupertypeNamed(type, _buildContextName);

String? typeName(DartType? type) =>
    type is InterfaceType ? type.element.name : null;

bool isImplicitSetState(MethodInvocation node) =>
    node.methodName.name == setStateName && node.target == null;

bool isStreamListen(MethodInvocation node) =>
    node.methodName.name == listenName &&
    typeName(node.staticType) == 'StreamSubscription';

String? fieldName(Expression? expression) => switch (expression) {
  SimpleIdentifier() => expression.name,
  PropertyAccess() => expression.propertyName.name,
  _ => null,
};

bool isNavigatorTarget(Expression? target) =>
    (target is SimpleIdentifier && target.name == _navigatorName) ||
    typeName(target?.staticType) == _navigatorStateName;

bool isMountedCheck(Expression expression) => switch (expression) {
  SimpleIdentifier() => expression.name == _mountedName,
  PrefixedIdentifier() => expression.identifier.name == _mountedName,
  PropertyAccess() => expression.propertyName.name == _mountedName,
  ParenthesizedExpression() => isMountedCheck(expression.expression),
  _ => false,
};

bool isBuilderArgument(FunctionExpression function) {
  final parent = function.parent;
  if (parent is! NamedArgument) return false;
  final name = parent.name.lexeme.toLowerCase();
  return name.endsWith(_builderSuffix) || name == buildName;
}

String? _owningMethodName(AstNode node, {required bool throughBuilders}) {
  for (var parent = node.parent; parent != null; parent = parent.parent) {
    if (parent is MethodDeclaration) return parent.name.lexeme;
    if (parent is FunctionDeclaration) return null;
    if (parent is! FunctionExpression) continue;
    if (!throughBuilders || !isBuilderArgument(parent)) return null;
  }
  return null;
}

bool isBuildPhase(AstNode node) =>
    _owningMethodName(node, throughBuilders: true) == buildName;

bool isDirectlyIn(AstNode node, String methodName) =>
    _owningMethodName(node, throughBuilders: false) == methodName;

List<MethodInvocation> callsInMethod(
  ClassDeclaration node,
  String methodName,
  Set<String> names,
) {
  final collector = _InvocationCollector(names);
  for (final member in node.body.childEntities) {
    if (member is MethodDeclaration && member.name.lexeme == methodName) {
      member.accept(collector);
    }
  }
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
