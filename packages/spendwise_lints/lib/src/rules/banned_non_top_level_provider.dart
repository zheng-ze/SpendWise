import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:spendwise_lints/src/banned_rule.dart';
import 'package:spendwise_lints/src/rules/creation_support.dart';
import 'package:spendwise_lints/src/rules/riverpod_support.dart';

class BannedNonTopLevelProvider extends BannedRule {
  BannedNonTopLevelProvider()
    : super(
        'RIVER-4',
        banned: 'a provider created inside build or a function',
        alternative: 'use a top-level provider',
        description:
            'A provider created inside build or a function is a new provider '
            'on every call, so it never shares or keeps state.',
      );

  @override
  void registerVisitors(RuleVisitorRegistry registry, RuleContext context) {
    final visitor = _Visitor(this)..register(registry, this);
    registry
      ..addMethodInvocation(this, visitor)
      ..addFunctionExpressionInvocation(this, visitor);
  }
}

class _Visitor extends CreationVisitor {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitCreation(Creation creation) => _check(creation.node);

  @override
  void visitMethodInvocation(MethodInvocation node) => _check(node);

  @override
  void visitFunctionExpressionInvocation(FunctionExpressionInvocation node) =>
      _check(node);

  void _check(AstNode node) {
    if (providerChain(node) == null) return;
    if (isTopLevelInitializer(node)) return;
    rule.reportAtNode(node);
  }
}
