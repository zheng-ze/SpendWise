import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

import 'lifecycle_support.dart';
import 'money_support.dart';

class BannedUnguardedSetState extends AnalysisRule {
  BannedUnguardedSetState()
    : super(
        name: 'life_3',
        description:
            'setState after an await throws when the State unmounted while '
            'the future was pending.',
      );

  static const LintCode code = LintCode(
    'life_3',
    'LIFE-3: setState after await without a mounted check is banned',
    correctionMessage: 'Check mounted first.',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (!isProductionFile(context.definingUnit.file.path)) return;
    registry.addMethodInvocation(this, _Visitor(this));
  }
}

class _Awaits extends RecursiveAstVisitor<void> {
  _Awaits(this.before);

  final int before;
  int lastEnd = -1;

  @override
  void visitFunctionExpression(FunctionExpression node) {}

  @override
  void visitAwaitExpression(AwaitExpression node) {
    if (node.end <= before && node.end > lastEnd) lastEnd = node.end;
    super.visitAwaitExpression(node);
  }
}

bool _checksMounted(Expression expression, {required bool positive}) {
  if (expression is ParenthesizedExpression) {
    return _checksMounted(expression.expression, positive: positive);
  }
  if (positive && isMountedCheck(expression)) return true;
  if (!positive && expression is PrefixExpression) {
    return expression.operator.type == TokenType.BANG &&
        isMountedCheck(expression.operand);
  }
  if (expression is! BinaryExpression) return false;
  final joiner = positive ? TokenType.AMPERSAND_AMPERSAND : TokenType.BAR_BAR;
  if (expression.operator.type != joiner) return false;
  return _checksMounted(expression.leftOperand, positive: positive) ||
      _checksMounted(expression.rightOperand, positive: positive);
}

bool _isNegatedMounted(Expression expression) =>
    _checksMounted(expression, positive: false);

bool _isPositiveMounted(Expression expression) =>
    _checksMounted(expression, positive: true);

bool _exits(Statement statement) {
  if (statement is ReturnStatement) return true;
  if (statement is! Block) return false;
  final last = statement.statements.lastOrNull;
  if (last is ReturnStatement) return true;
  return last is ExpressionStatement && last.expression is ThrowExpression;
}

bool _guardsAfter(Statement statement, int awaitEnd, int callOffset) {
  if (statement is! IfStatement) return false;
  if (statement.offset < awaitEnd || statement.end > callOffset) return false;
  return _isNegatedMounted(statement.expression) &&
      _exits(statement.thenStatement);
}

bool _enclosedByPositiveIf(AstNode node, int awaitEnd) {
  for (var parent = node.parent; parent != null; parent = parent.parent) {
    if (parent is FunctionBody) return false;
    if (parent is! IfStatement) continue;
    final inThen = node.offset >= parent.thenStatement.offset;
    final inElse =
        parent.elseStatement != null &&
        node.offset >= parent.elseStatement!.offset;
    if (parent.expression.offset < awaitEnd) continue;
    if (inThen && !inElse && _isPositiveMounted(parent.expression)) {
      return true;
    }
    if (inElse && _isNegatedMounted(parent.expression)) return true;
  }
  return false;
}

bool _precededByGuard(AstNode node, int awaitEnd) {
  for (var parent = node.parent; parent != null; parent = parent.parent) {
    if (parent is FunctionBody) return false;
    if (parent is! Block) continue;
    final siblings = parent.statements;
    if (siblings.any((s) => _guardsAfter(s, awaitEnd, node.offset))) {
      return true;
    }
  }
  return false;
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (!isImplicitSetState(node)) return;
    final body = node.thisOrAncestorOfType<FunctionBody>();
    if (body == null || !body.isAsynchronous) return;
    final cls = node.thisOrAncestorOfType<ClassDeclaration>();
    if (cls == null || !isStateClass(cls)) return;
    final awaits = _Awaits(node.offset);
    body.accept(awaits);
    final awaitEnd = awaits.lastEnd;
    if (awaitEnd < 0) return;
    if (_enclosedByPositiveIf(node, awaitEnd)) return;
    if (_precededByGuard(node, awaitEnd)) return;
    rule.reportAtNode(node.methodName);
  }
}
