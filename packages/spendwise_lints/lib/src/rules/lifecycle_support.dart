import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:spendwise_lints/src/rules/creation_support.dart';
import 'package:spendwise_lints/src/rules/receiver_support.dart';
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

const _synchronousIterableMethods = {
  'any',
  'every',
  'expand',
  'firstWhere',
  'fold',
  'forEach',
  'indexWhere',
  'lastWhere',
  'map',
  'reduce',
  'removeWhere',
  'retainWhere',
  'singleWhere',
  'skipWhile',
  'sort',
  'takeWhile',
  'where',
};
const _iterableTypeNames = ['Iterable', 'Map'];

bool isDisposableType(DartType? type) =>
    disposableTypes.any((name) => hasSupertypeNamed(type, name));

bool runsSynchronously(Expression function) {
  if (function is FunctionExpression) {
    if (function.body.isAsynchronous) return false;
    if (_isInvokedInPlace(function)) return true;
  }
  final parent = function.parent;
  final arguments = parent is NamedArgument ? parent.parent : parent;
  if (arguments is! ArgumentList) return false;
  final call = arguments.parent;
  if (call is MethodInvocation) return _iterates(call);
  final creation = creationOf(call);
  return creation?.className == 'List' && creation?.name == 'generate';
}

bool _isInvokedInPlace(FunctionExpression function) {
  final parent = function.parent;
  if (parent is! ParenthesizedExpression) return false;
  final call = parent.parent;
  return call is FunctionExpressionInvocation && call.function == parent;
}

bool _iterates(MethodInvocation call) {
  if (!_synchronousIterableMethods.contains(call.methodName.name)) return false;
  final type = receiverTypeOf(call, call.realTarget);
  return _iterableTypeNames.any((name) => hasSupertypeNamed(type, name));
}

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
    node.methodName.name == setStateName && _isOnThis(node);

bool _isOnThis(MethodInvocation node) {
  final target = node.realTarget;
  return target == null || target is ThisExpression;
}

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
    if (parent is! FunctionExpression || runsSynchronously(parent)) continue;
    if (!throughBuilders || !isBuilderArgument(parent)) return null;
  }
  return null;
}

bool isBuildPhase(AstNode node) =>
    _owningMethodName(node, throughBuilders: true) == buildName;

bool isDirectlyIn(AstNode node, String methodName) =>
    _owningMethodName(node, throughBuilders: false) == methodName;

Iterable<MethodDeclaration> methodsNamed(ClassDeclaration node, String name) =>
    node.body.childEntities.whereType<MethodDeclaration>().where(
      (method) => method.name.lexeme == name,
    );

List<MethodInvocation> callsInMethod(
  ClassDeclaration node,
  String methodName,
  Set<String> names,
) => callsReachableFrom(node, methodsNamed(node, methodName), names);

List<MethodInvocation> callsReachableFrom(
  ClassDeclaration node,
  Iterable<AstNode> roots,
  Set<String> names,
) {
  final collector = _InvocationCollector(node, names);
  for (final root in roots) {
    root.accept(collector);
  }
  return collector.found;
}

class _InvocationCollector extends RecursiveAstVisitor<void> {
  _InvocationCollector(this.owner, this.names);

  final ClassDeclaration owner;
  final Set<String> names;
  final found = <MethodInvocation>[];
  final _followed = <String>{};

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (names.contains(node.methodName.name)) found.add(node);
    if (_isOnThis(node)) _follow(node.methodName.name);
    super.visitMethodInvocation(node);
  }

  void _follow(String name) {
    if (!_followed.add(name)) return;
    for (final method in methodsNamed(owner, name)) {
      method.accept(this);
    }
  }
}
