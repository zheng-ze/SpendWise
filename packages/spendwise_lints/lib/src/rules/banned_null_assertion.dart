import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:spendwise_lints/src/rules/type_support.dart';

class BannedNullAssertion extends AnalysisRule {
  BannedNullAssertion()
    : super(
        name: 'type_1',
        description:
            'The null assertion operator throws when the value is null, '
            'and a guard in the same function does not stay in step with it.',
      );

  static const LintCode code = LintCode(
    'type_1',
    'TYPE-1: the null assertion operator ! is banned',
    correctionMessage: 'Use firstOrNull, a guard clause, or pattern matching.',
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
