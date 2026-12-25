import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:spendwise_lints/src/banned_rule.dart';
import 'package:spendwise_lints/src/rules/error_support.dart';
import 'package:spendwise_lints/src/rules/path_support.dart';

class BannedValidationAssert extends BannedRule {
  BannedValidationAssert()
    : super(
        'ERR-7',
        banned:
            'assert used for input validation in domain, analysis, ocr and '
            'app code outside ui',
        alternative:
            'use a typed exception; release builds strip assert. A debug-only '
            'assert(() { ... }()) block and debugAssert calls are allowed',
        description:
            'Release builds strip assert, so it cannot validate input.',
      );

  @override
  bool appliesTo(String path) => isRecoverableFailureFile(path);

  @override
  void registerVisitors(RuleVisitorRegistry registry, RuleContext context) {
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
