import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:spendwise_lints/src/rules/creation_support.dart';
import 'package:spendwise_lints/src/rules/lifecycle_support.dart';
import 'package:spendwise_lints/src/rules/type_support.dart';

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
const _overrideWithName = 'overrideWith';
const _providerOrFamilyName = 'ProviderOrFamily';

bool isRefType(DartType? type) =>
    _refTypeNames.any((name) => hasSupertypeNamed(type, name));

bool isNotifierType(DartType? type) =>
    _notifierTypeNames.any((name) => hasSupertypeNamed(type, name));

bool isAsyncValueType(DartType? type) =>
    hasSupertypeNamed(type, _asyncValueName);

bool isRefCall(MethodInvocation node, String name) =>
    node.methodName.name == name && isRefType(node.target?.staticType);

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

List<String>? _constructorChain(Creation creation) {
  final className = creation.className;
  if (className == null) return null;
  return [className, ?creation.name];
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
    InstanceCreationExpression() ||
    DotShorthandConstructorInvocation() => _constructorChain(creationOf(node)!),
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
  if (call == null) return false;
  return providerChain(call) != null || _isProviderOverride(call);
}

bool _isProviderOverride(AstNode call) {
  if (call is! MethodInvocation) return false;
  if (call.methodName.name != _overrideWithName) return false;
  return hasSupertypeNamed(call.realTarget?.staticType, _providerOrFamilyName);
}

bool isReactiveBody(AstNode node) => _runsReactively(node, {});

bool _runsReactively(AstNode node, Set<Element> visited) {
  for (var parent = node.parent; parent != null; parent = parent.parent) {
    if (parent is MethodDeclaration) return parent.name.lexeme == buildName;
    if (parent is FunctionDeclaration) return false;
    if (parent is! FunctionExpression) continue;
    final declaration = parent.parent;
    if (declaration is FunctionDeclaration &&
        declaration.parent is FunctionDeclarationStatement) {
      return _isCalledReactively(declaration, visited);
    }
    if (_isProviderCreateCallback(parent)) return true;
    if (runsSynchronously(parent)) continue;
    if (!isBuilderArgument(parent)) return false;
    if (_declaresRef(parent)) return true;
  }
  return false;
}

bool _isCalledReactively(
  FunctionDeclaration declaration,
  Set<Element> visited,
) {
  final element = declaration.declaredFragment?.element;
  if (element == null || !visited.add(element)) return false;
  final uses = _Uses(element);
  declaration.parent?.parent?.accept(uses);
  return uses.found.any((use) => _runsReactively(use, visited));
}

class _Uses extends RecursiveAstVisitor<void> {
  _Uses(this.function);

  final Element function;
  final found = <AstNode>[];

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (node.element != function) return;
    if (_isCall(node) || runsSynchronously(node)) found.add(node);
  }

  bool _isCall(SimpleIdentifier node) {
    final parent = node.parent;
    return (parent is MethodInvocation && parent.methodName == node) ||
        (parent is FunctionExpressionInvocation && parent.function == node);
  }
}

bool _declaresRef(FunctionExpression function) {
  final parameters =
      function.parameters?.parameters ?? const <FormalParameter>[];
  return parameters.any(
    (parameter) => isRefType(parameter.declaredFragment?.element.type),
  );
}
