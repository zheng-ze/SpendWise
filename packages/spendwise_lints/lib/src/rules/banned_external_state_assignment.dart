import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:spendwise_lints/src/rules/money_support.dart';
import 'package:spendwise_lints/src/rules/riverpod_support.dart';

const _stateName = 'state';

class BannedExternalStateAssignment extends AnalysisRule {
  BannedExternalStateAssignment()
    : super(
        name: 'river_1',
        description:
            'A notifier owns its state, so an outside write skips its '
            'invariants and cannot be traced to one method.',
      );

  static const LintCode code = LintCode(
    'river_1',
    'RIVER-1: assigning .state from outside the notifier is banned',
    correctionMessage: 'Use a notifier method.',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (!isProductionFile(context.definingUnit.file.path)) return;
    final visitor = _Visitor(this);
    registry.addAssignmentExpression(this, visitor);
    registry.addPrefixExpression(this, visitor);
    registry.addPostfixExpression(this, visitor);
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
