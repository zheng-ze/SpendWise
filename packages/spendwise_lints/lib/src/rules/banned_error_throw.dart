import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:spendwise_lints/src/banned_rule.dart';
import 'package:spendwise_lints/src/rules/error_support.dart';
import 'package:spendwise_lints/src/rules/path_support.dart';

class BannedErrorThrow extends BannedRule {
  BannedErrorThrow()
    : super(
        'ERR-6',
        banned:
            'throwing an Error subtype for a recoverable failure in domain, '
            'analysis, ocr and app code outside ui',
        alternative: 'use a typed exception such as LedgerError',
        description:
            'An Error signals a programmer bug and callers must not catch it, '
            'so a recoverable failure is a typed Exception.',
      );

  @override
  bool appliesTo(String path) => isRecoverableFailureFile(path);

  @override
  void registerVisitors(RuleVisitorRegistry registry, RuleContext context) {
    registry.addThrowExpression(this, _Visitor(this));
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitThrowExpression(ThrowExpression node) {
    if (isErrorType(node.expression.staticType)) rule.reportAtNode(node);
  }
}
