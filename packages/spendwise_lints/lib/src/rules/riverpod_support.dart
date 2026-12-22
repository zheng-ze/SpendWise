import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:spendwise_lints/src/rules/lifecycle_support.dart';
import 'package:spendwise_lints/src/rules/widget_support.dart';

const _providerConstructors = {
  'Provider',
  'FutureProvider',
  'StreamProvider',
  'NotifierProvider',
  'AsyncNotifierProvider',
  'StreamNotifierProvider',
  'StateProvider',
  'StateNotifierProvider',
  'ChangeNotifierProvider',
};
const autoDisposeName = 'autoDispose';
const Set<String> _providerModifiers = {autoDisposeName, 'family'};
const _refTypeNames = ['Ref', 'WidgetRef'];
const _notifierTypeNames = [
  'Notifier',
  'AsyncNotifier',
  'StreamNotifier',
  'StateNotifier',
  'StateController',
];
const _asyncValueName = 'AsyncValue';

bool isRefType(DartType? type) =>
    _refTypeNames.any((name) => hasSupertypeNamed(type, name));

bool isNotifierType(DartType? type) =>
    _notifierTypeNames.any((name) => hasSupertypeNamed(type, name));

bool isAsyncValueType(DartType? type) =>
    hasSupertypeNamed(type, _asyncValueName);

bool isRefCall(MethodInvocation node, String name) =>
    node.methodName.name == name && isRefType(node.target?.staticType);

(Expression, SimpleIdentifier)? memberAccess(Expression? expression) =>
    switch (expression) {
      PrefixedIdentifier() => (expression.prefix, expression.identifier),
      PropertyAccess() => (expression.realTarget, expression.propertyName),
      _ => null,
    };

List<String>? _targetChain(Expression? expression) => switch (expression) {
  SimpleIdentifier() => [expression.name],
  PrefixedIdentifier() => [expression.prefix.name, expression.identifier.name],
  PropertyAccess() => _propertyChain(expression),
  _ => null,
};

List<String>? _propertyChain(PropertyAccess node) {
  final head = _targetChain(node.target);
  if (head == null) return null;
  return [...head, node.propertyName.name];
}

List<String>? _constructorChain(InstanceCreationExpression node) {
  final className = createdClassName(node);
  if (className == null) return null;
  final constructorName = node.constructorName.name?.name;
  return [className, ?constructorName];
}

List<String>? _invocationChain(MethodInvocation node) {
  final head = _targetChain(node.target);
  if (head == null) return null;
  return [...head, node.methodName.name];
}

bool _isProviderChain(List<String>? chain) {
  if (chain == null || chain.isEmpty) return false;
  if (!_providerConstructors.contains(chain.first)) return false;
  return chain.skip(1).every(_providerModifiers.contains);
}

List<String>? providerChain(AstNode node) {
  final chain = switch (node) {
    InstanceCreationExpression() => _constructorChain(node),
    MethodInvocation() => _invocationChain(node),
    FunctionExpressionInvocation() => _targetChain(node.function),
    _ => null,
  };
  return _isProviderChain(chain) ? chain : null;
}

bool isTopLevelInitializer(AstNode node) {
  final variable = node.parent;
  if (variable is! VariableDeclaration) return false;
  if (variable.initializer != node) return false;
  return variable.parent?.parent is TopLevelVariableDeclaration;
}

bool _isProviderCreateCallback(FunctionExpression function) {
  final arguments = function.parent;
  if (arguments is! ArgumentList) return false;
  if (arguments.arguments.firstOrNull != function) return false;
  final call = arguments.parent;
  return call != null && providerChain(call) != null;
}

bool isReactiveBody(AstNode node) {
  for (var parent = node.parent; parent != null; parent = parent.parent) {
    if (parent is MethodDeclaration) return parent.name.lexeme == buildName;
    if (parent is FunctionDeclaration) return false;
    if (parent is! FunctionExpression) continue;
    if (_isProviderCreateCallback(parent)) return true;
    if (!isBuilderArgument(parent)) return false;
    if (_declaresRef(parent)) return true;
  }
  return false;
}

bool _declaresRef(FunctionExpression function) {
  final parameters =
      function.parameters?.parameters ?? const <FormalParameter>[];
  return parameters.any(
    (parameter) => isRefType(parameter.declaredFragment?.element.type),
  );
}
