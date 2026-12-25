import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:spendwise_lints/src/banned_rule.dart';
import 'package:spendwise_lints/src/rules/money_support.dart';
import 'package:spendwise_lints/src/rules/path_support.dart';

const Set<TokenType> _shiftOperators = {
  TokenType.LT_LT,
  TokenType.GT_GT,
  TokenType.GT_GT_GT,
};
const Set<TokenType> _compoundShiftOperators = {
  TokenType.LT_LT_EQ,
  TokenType.GT_GT_EQ,
  TokenType.GT_GT_GT_EQ,
};
const Set<TokenType> _equalityOperators = {TokenType.EQ_EQ, TokenType.BANG_EQ};
const Set<TokenType> _moneyArithmeticOperators = {
  TokenType.PERCENT,
  TokenType.TILDE_SLASH,
};

class BannedMoneyOperators extends BannedRule {
  BannedMoneyOperators()
    : super(
        'MONEY-10',
        banned: '== on double, bit shifts, and ~/ or % on amounts',
        alternative: 'use Decimal comparison and arithmetic',
        plural: true,
        description:
            'Comparing doubles with ==, bit shifts and integer division or '
            'modulo on amounts give wrong or surprising results.',
      );

  @override
  bool appliesTo(String path) => isCheckedFile(path);

  @override
  void registerVisitors(RuleVisitorRegistry registry, RuleContext context) {
    final visitor = _Visitor(this);
    registry
      ..addBinaryExpression(this, visitor)
      ..addAssignmentExpression(this, visitor);
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitBinaryExpression(BinaryExpression node) {
    final type = node.operator.type;
    final left = node.leftOperand.staticType;
    if (_shiftOperators.contains(type)) {
      rule.reportAtNode(node);
    } else if (_equalityOperators.contains(type) && _comparesDoubles(node)) {
      rule.reportAtNode(node);
    } else if (_moneyArithmeticOperators.contains(type) && isMoneyType(left)) {
      rule.reportAtNode(node);
    }
  }

  @override
  void visitAssignmentExpression(AssignmentExpression node) {
    final type = node.operator.type;
    final shifts = _compoundShiftOperators.contains(type);
    final truncates =
        type == TokenType.PERCENT_EQ && isMoneyType(node.readType);
    if (shifts || truncates) rule.reportAtNode(node);
  }

  bool _comparesDoubles(BinaryExpression node) {
    if (node.leftOperand is NullLiteral || node.rightOperand is NullLiteral) {
      return false;
    }
    return isDoubleType(node.leftOperand.staticType) ||
        isDoubleType(node.rightOperand.staticType);
  }
}
