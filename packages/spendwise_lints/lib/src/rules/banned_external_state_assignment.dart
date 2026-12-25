import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:spendwise_lints/src/banned_rule.dart';
import 'package:spendwise_lints/src/rules/ast_support.dart';
import 'package:spendwise_lints/src/rules/riverpod_support.dart';

const _stateName = 'state';

class BannedExternalStateAssignment extends BannedRule {
  BannedExternalStateAssignment()
    : super(
        'RIVER-1',
        banned: 'assigning .state from outside the notifier',
        alternative: 'use a notifier method',
        description:
            'A notifier owns its state, so an outside write skips its '
            'invariants and cannot be traced to one method.',
      );

  @override
  void registerVisitors(RuleVisitorRegistry registry, RuleContext context) {
    final visitor = _Visitor(this);
    registry
      ..addAssignmentExpression(this, visitor)
      ..addPrefixExpression(this, visitor)
      ..addPostfixExpression(this, visitor);
  }
}

bool _isCounting(Token operator) =>
    operator.type == TokenType.PLUS_PLUS ||
    operator.type == TokenType.MINUS_MINUS;

bool _isOwnReceiver(Expression receiver) =>
    receiver is ThisExpression || receiver is SuperExpression;

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitAssignmentExpression(AssignmentExpression node) =>
      _check(node.leftHandSide);

  @override
  void visitPrefixExpression(PrefixExpression node) {
    if (_isCounting(node.operator)) _check(node.operand);
  }

  @override
  void visitPostfixExpression(PostfixExpression node) {
    if (_isCounting(node.operator)) _check(node.operand);
  }

  void _check(Expression target) {
    final access = memberAccess(target);
    if (access == null) return;
    final (receiver, name) = access;
    if (name.name != _stateName) return;
    if (_isOwnReceiver(receiver)) return;
    if (isNotifierType(receiver.staticType)) rule.reportAtNode(name);
  }
}
