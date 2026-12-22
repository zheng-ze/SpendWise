import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:spendwise_lints/src/rules/error_support.dart';

class BannedValidationAssert extends AnalysisRule {
  BannedValidationAssert()
    : super(
        name: 'err_7',
        description:
            'Release builds strip assert, so it cannot validate input.',
      );

  static const LintCode code = LintCode(
    'err_7',
    'ERR-7: assert used for input validation is banned',
    correctionMessage:
        'Use a typed exception; release builds strip assert. A debug-only '
        'assert(() { ... }()) block and debugAssert calls are allowed.',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (!isRecoverableFailureFile(context.definingUnit.file.path)) return;
    final visitor = _Visitor(this);
    registry
      ..addAssertStatement(this, visitor)
      ..addAssertInitializer(this, visitor);
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitAssertStatement(AssertStatement node) {
    if (!isDebugOnlyCondition(node.condition)) rule.reportAtNode(node);
  }

  @override
  void visitAssertInitializer(AssertInitializer node) {
    if (!isDebugOnlyCondition(node.condition)) rule.reportAtNode(node);
  }
}
