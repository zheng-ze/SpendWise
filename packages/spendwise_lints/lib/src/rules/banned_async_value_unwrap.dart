import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:spendwise_lints/src/rules/money_support.dart';
import 'package:spendwise_lints/src/rules/riverpod_support.dart';

const _valueName = 'value';
const _requireValueName = 'requireValue';

class BannedAsyncValueUnwrap extends AnalysisRule {
  BannedAsyncValueUnwrap()
    : super(
        name: 'river_7',
        description:
            'Forcing an AsyncValue to its value throws while it is loading or '
            'in error, so the screen crashes instead of showing that state.',
      );

  static const LintCode code = LintCode(
    'river_7',
    'RIVER-7: AsyncValue.value! and requireValue are banned',
    correctionMessage: 'Use when or a switch.',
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
    registry
      ..addPostfixExpression(this, visitor)
      ..addPrefixedIdentifier(this, visitor)
      ..addPropertyAccess(this, visitor);
  }
}

bool _readsAsyncValue(Expression expression, String name) {
  final access = memberAccess(expression);
  if (access == null) return false;
  final (receiver, member) = access;
  return member.name == name && isAsyncValueType(receiver.staticType);
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitPostfixExpression(PostfixExpression node) {
    if (node.operator.type != TokenType.BANG) return;
    final operand = node.operand.unParenthesized;
    if (_readsAsyncValue(operand, _valueName)) rule.reportAtNode(node);
  }

  @override
  void visitPrefixedIdentifier(PrefixedIdentifier node) {
    if (_readsAsyncValue(node, _requireValueName)) rule.reportAtNode(node);
  }

  @override
  void visitPropertyAccess(PropertyAccess node) {
    if (_readsAsyncValue(node, _requireValueName)) rule.reportAtNode(node);
  }
}
