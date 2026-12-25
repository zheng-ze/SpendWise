import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:spendwise_lints/src/rules/creation_support.dart';
import 'package:spendwise_lints/src/rules/money_support.dart';
import 'package:spendwise_lints/src/rules/widget_support.dart';

const semanticsClass = 'Semantics';
const tooltipClass = 'Tooltip';
const textClass = 'Text';
const iconButtonClass = 'IconButton';
const tooltipArgument = 'tooltip';
const semanticLabelArgument = 'semanticLabel';

const _tapArguments = ['onTap', 'onDoubleTap', 'onLongPress', 'onPressed'];

bool isSetArgument(ArgumentList arguments, String name) {
  final value = namedArgumentOf(arguments, name);
  return value != null && value is! NullLiteral;
}

bool isCreationOf(AstNode node, Set<String> classNames) =>
    classNames.contains(creationOf(node)?.className);

bool isTappableCreation(AstNode node, Set<String> classNames) {
  if (!isCreationOf(node, classNames)) return false;
  final arguments = creationOf(node)!.arguments;
  return _tapArguments.any((name) => isSetArgument(arguments, name));
}

bool isSemanticsOrText(AstNode node) =>
    isCreationOf(node, {semanticsClass, textClass});

Iterable<AstNode> widgetAncestors(AstNode node) => _ancestorsOf(node, {});

bool subtreeHas(AstNode node, bool Function(AstNode) test) {
  final finder = _SubtreeFinder(test, _initializersOf(node));
  node.accept(finder);
  return finder.found;
}

bool _isMemberBoundary(AstNode node) =>
    node is MethodDeclaration ||
    node is FunctionDeclaration ||
    node is CompilationUnit;

Iterable<AstNode> _ancestorsOf(AstNode node, Set<Element> visited) sync* {
  var current = node.parent;
  while (current != null && !_isMemberBoundary(current)) {
    yield current;
    if (current is VariableDeclaration) {
      yield* _referenceAncestors(current, visited);
    }
    current = current.parent;
  }
}

Iterable<AstNode> _referenceAncestors(
  VariableDeclaration declaration,
  Set<Element> visited,
) sync* {
  final element = declaration.declaredFragment?.element;
  final body = declaration.thisOrAncestorOfType<FunctionBody>();
  if (element == null || body == null || !visited.add(element)) return;
  final finder = _ReferenceFinder(element);
  body.accept(finder);
  for (final reference in finder.references) {
    yield reference;
    yield* _ancestorsOf(reference, visited);
  }
}

FunctionBody? _outermostBody(AstNode node) {
  FunctionBody? outermost;
  var current = node.thisOrAncestorOfType<FunctionBody>();
  while (current != null) {
    outermost = current;
    current = current.parent?.thisOrAncestorOfType<FunctionBody>();
  }
  return outermost;
}

final _initializerCache = Expando<Map<Element, Expression>>();

Map<Element, Expression> _initializersOf(AstNode node) {
  final body = _outermostBody(node);
  if (body == null) return const {};
  return _initializerCache[body] ??= _collectInitializers(body);
}

Map<Element, Expression> _collectInitializers(FunctionBody body) {
  final collector = _InitializerCollector();
  body.accept(collector);
  return collector.initializers;
}

class _ReferenceFinder extends RecursiveAstVisitor<void> {
  _ReferenceFinder(this.target);

  final Element target;
  final List<SimpleIdentifier> references = [];

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (node.element == target) references.add(node);
  }
}

class _InitializerCollector extends RecursiveAstVisitor<void> {
  final Map<Element, Expression> initializers = {};

  @override
  void visitVariableDeclaration(VariableDeclaration node) {
    final element = node.declaredFragment?.element;
    final initializer = node.initializer;
    if (element != null && initializer != null) {
      initializers[element] = initializer;
    }
    super.visitVariableDeclaration(node);
  }
}

class _SubtreeFinder extends RecursiveAstVisitor<void> {
  _SubtreeFinder(this.test, this.initializers);

  final bool Function(AstNode) test;
  final Map<Element, Expression> initializers;
  final Set<Element> _visited = {};
  bool found = false;

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    if (test(node)) found = true;
    if (!found) super.visitInstanceCreationExpression(node);
  }

  @override
  void visitDotShorthandConstructorInvocation(
    DotShorthandConstructorInvocation node,
  ) {
    if (test(node)) found = true;
    if (!found) super.visitDotShorthandConstructorInvocation(node);
  }

  @override
  void visitFunctionExpression(FunctionExpression node) {
    if (isBuilderFunction(node)) super.visitFunctionExpression(node);
  }

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    final element = node.element;
    final initializer = initializers[element];
    if (found || initializer == null || !_visited.add(element!)) return;
    initializer.accept(this);
  }
}
