import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:spendwise_lints/src/banned_rule.dart';
import 'package:spendwise_lints/src/rules/path_support.dart';

class BannedNullAssertion extends BannedRule {
  BannedNullAssertion()
    : super(
        'TYPE-1',
        banned: 'the null assertion operator !',
        alternative: 'use firstOrNull, a guard clause, or pattern matching',
        description:
            'The null assertion operator throws when the value is null, '
            'and a guard in the same function does not stay in step with it.',
      );

  @override
  bool appliesTo(String path) => isTypeCheckedFile(path);

  @override
  void registerVisitors(RuleVisitorRegistry registry, RuleContext context) {
    final visitor = _Visitor(this);
    registry
      ..addPostfixExpression(this, visitor)
      ..addNullAssertPattern(this, visitor);
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitPostfixExpression(PostfixExpression node) {
    if (node.operator.type == TokenType.BANG) rule.reportAtNode(node);
  }

  @override
  void visitNullAssertPattern(NullAssertPattern node) {
    rule.reportAtNode(node);
  }
}
