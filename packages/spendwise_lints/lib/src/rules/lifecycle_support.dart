import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:spendwise_lints/src/rules/creation_support.dart';
import 'package:spendwise_lints/src/rules/receiver_support.dart';
import 'package:spendwise_lints/src/rules/type_support.dart';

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

const _eagerIterableMethods = {
  'any',
  'every',
  'firstWhere',
  'fold',
  'forEach',
  'indexWhere',
  'lastWhere',
  'reduce',
  'removeWhere',
  'retainWhere',
  'singleWhere',
  'sort',
};
const _lazyIterableMethods = {
  'expand',
  'map',
  'skipWhile',
  'takeWhile',
  'where',
};
const Set<String> _lazyViews = {
  ..._lazyIterableMethods,
  'cast',
  'followedBy',
  'indexed',
  'iterator',
  'nonNulls',
  'skip',
  'take',
  'whereType',
};
const _copyingCalls = {'addAll', 'from', 'insertAll', 'of'};
const _mapTypeName = 'Map';
const List<String> _iterableTypeNames = ['Iterable', _mapTypeName];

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
  final name = call.methodName.name;
  final isLazy = _lazyIterableMethods.contains(name);
  if (!isLazy && !_eagerIterableMethods.contains(name)) return false;
  final type = receiverTypeOf(call, call.realTarget);
  if (!_iterableTypeNames.any((name) => hasSupertypeNamed(type, name))) {
    return false;
  }
  return !isLazy || hasSupertypeNamed(type, _mapTypeName) || _isRead(call);
}

bool _isRead(Expression iterable) {
  final parent = iterable.parent;
  return switch (parent) {
    ParenthesizedExpression() => _isRead(parent),
    SpreadElement() || ForEachParts() => true,
    MethodInvocation() => _readsView(parent, parent.methodName.name),
    PropertyAccess() => _readsView(parent, parent.propertyName.name),
    PrefixedIdentifier() => _readsView(parent, parent.identifier.name),
    VariableDeclaration() => _isReadNearby(parent),
    ArgumentList() => _isCopy(parent.parent),
    _ => false,
  };
}

bool _isReadNearby(VariableDeclaration variable) {
  final reads = _LocalReads(variable);
  variable.thisOrAncestorOfType<FunctionBody>()?.accept(reads);
  return reads.found;
}

bool _readsView(Expression access, String member) =>
    !_lazyViews.contains(member) || _isRead(access);

bool _isCopy(AstNode? call) {
  if (call is MethodInvocation) {
    return _copyingCalls.contains(call.methodName.name);
  }
  return _copyingCalls.contains(creationOf(call)?.name);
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
  return isBuilderName(parent.name.lexeme);
}

bool isBuilderName(String argumentName) {
  final name = argumentName.toLowerCase();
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
  final _followed = <Element>{};

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (names.contains(node.methodName.name)) found.add(node);
    if (_isOnThis(node)) _follow(node.methodName.element?.baseElement);
    super.visitMethodInvocation(node);
  }

  void _follow(Element? called) {
    if (called == null || !_followed.add(called)) return;
    for (final method in owner.body.childEntities) {
      if (method is! MethodDeclaration) continue;
      if (method.declaredFragment?.element == called) method.accept(this);
    }
  }
}

class _LocalReads extends RecursiveAstVisitor<void> {
  _LocalReads(this.variable);

  final VariableDeclaration variable;
  bool found = false;

  @override
  void visitVariableDeclaration(VariableDeclaration node) {
    if (node != variable) super.visitVariableDeclaration(node);
  }

  @override
  void visitFunctionExpression(FunctionExpression node) {
    if (runsSynchronously(node)) super.visitFunctionExpression(node);
  }

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (node.element != variable.declaredFragment?.element) return;
    found = found || _isRead(node);
  }
}
