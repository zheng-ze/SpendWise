import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/error/error.dart';
import 'package:spendwise_lints/src/rules/type_support.dart';

const _transactionName = 'transaction';
const _collectName = 'add';

class BannedAwaitInLoop extends AnalysisRule {
  BannedAwaitInLoop()
    : super(
        name: 'async_2',
        description:
            'An await inside a loop over independent work runs the calls one '
            'after another instead of together.',
      );

  static const LintCode code = LintCode(
    'async_2',
    'ASYNC-2: await inside a loop over independent work is banned',
    correctionMessage: 'Use Future.wait.',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (!isTypeCheckedFile(context.definingUnit.file.path)) return;
    final visitor = _Visitor(this);
    registry
      ..addForStatement(this, visitor)
      ..addForElement(this, visitor);
  }
}

class _Scan extends RecursiveAstVisitor<void> {
  int awaits = 0;
  bool unsafe = false;

  @override
  void visitAwaitExpression(AwaitExpression node) {
    awaits++;
    super.visitAwaitExpression(node);
  }

  @override
  void visitAssignmentExpression(AssignmentExpression node) {
    unsafe = true;
  }

  @override
  void visitPostfixExpression(PostfixExpression node) {
    unsafe = true;
  }

  @override
  void visitPrefixExpression(PrefixExpression node) {
    final mutates =
        node.operator.type == TokenType.PLUS_PLUS ||
        node.operator.type == TokenType.MINUS_MINUS;
    if (mutates) unsafe = true;
    super.visitPrefixExpression(node);
  }

  @override
  void visitThrowExpression(ThrowExpression node) {
    unsafe = true;
  }
}

class _References extends RecursiveAstVisitor<void> {
  _References(this.elements);

  final Set<Element> elements;
  bool found = false;

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    final element = node.element;
    if (element != null && elements.contains(element)) found = true;
  }
}

_Scan _scan(AstNode node) {
  final scan = _Scan();
  node.accept(scan);
  return scan;
}

bool _references(AstNode node, Set<Element> elements) {
  final references = _References(elements);
  node.accept(references);
  return references.found;
}

Element? _loopElement(ForLoopParts parts) =>
    parts is ForEachPartsWithDeclaration
    ? parts.loopVariable.declaredFragment?.element
    : null;

bool _inTransaction(AstNode node) {
  for (var parent = node.parent; parent != null; parent = parent.parent) {
    if (parent is MethodInvocation &&
        parent.methodName.name == _transactionName) {
      return true;
    }
  }
  return false;
}

Iterable<Element> _declaredIn(VariableDeclarationStatement statement) sync* {
  for (final variable in statement.variables.variables) {
    final element = variable.declaredFragment?.element;
    if (element != null) yield element;
  }
}

AwaitExpression? _discardedOrCollected(
  Statement statement,
  Set<Element> scope,
) {
  if (statement is! ExpressionStatement) return null;
  final expression = statement.expression;
  if (expression is AwaitExpression) return expression;
  if (expression is! MethodInvocation) return null;
  if (expression.methodName.name != _collectName) return null;
  final collection = expression.realTarget;
  final arguments = expression.argumentList.arguments;
  if (!isCollectionType(collection?.staticType)) return null;
  if (collection is! SimpleIdentifier || arguments.length != 1) return null;
  final added = arguments.single.argumentExpression;
  final element = collection.element;
  if (added is! AwaitExpression || element == null) return null;
  if (scope.contains(element) || _references(added, {element})) return null;
  return added;
}

AwaitExpression? _independentAwait(
  ForLoopParts parts,
  List<Statement> statements,
) {
  final loopElement = _loopElement(parts);
  if (loopElement == null) return null;
  final scope = {loopElement};
  AwaitExpression? target;
  for (final statement in statements) {
    if (statement is VariableDeclarationStatement) {
      final scan = _scan(statement);
      if (scan.awaits > 0 || scan.unsafe) return null;
      scope.addAll(_declaredIn(statement));
      continue;
    }
    final expression = _discardedOrCollected(statement, scope);
    if (expression == null || target != null) return null;
    final scan = _scan(expression);
    if (scan.awaits != 1 || scan.unsafe) return null;
    target = expression;
  }
  if (target == null || !_references(target.expression, scope)) return null;
  return target;
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitForStatement(ForStatement node) {
    final parts = node.forLoopParts;
    if (node.awaitKeyword != null || parts is! ForEachParts) return;
    final body = node.body;
    final statements = body is Block ? body.statements : [body];
    final target = _independentAwait(parts, statements);
    if (target == null || _inTransaction(node)) return;
    rule.reportAtNode(target);
  }

  @override
  void visitForElement(ForElement node) {
    final parts = node.forLoopParts;
    if (node.awaitKeyword != null || parts is! ForEachParts) return;
    final body = node.body;
    if (body is! AwaitExpression || _inTransaction(node)) return;
    final element = _loopElement(parts);
    final scan = _scan(body);
    if (element == null || scan.awaits != 1 || scan.unsafe) return;
    if (_references(body.expression, {element})) rule.reportAtNode(body);
  }
}
