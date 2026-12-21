import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:spendwise_lints/src/rules/error_support.dart';

class BannedErrorThrow extends AnalysisRule {
  BannedErrorThrow()
    : super(
        name: 'err_6',
        description:
            'An Error signals a programmer bug and callers must not catch it, '
            'so a recoverable failure is a typed Exception.',
      );

  static const LintCode code = LintCode(
    'err_6',
    'ERR-6: throwing an Error for a recoverable failure is banned',
    correctionMessage: 'Use a typed exception such as LedgerError.',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (!isRecoverableFailureFile(context.definingUnit.file.path)) return;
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
