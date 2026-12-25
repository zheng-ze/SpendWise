import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:spendwise_lints/src/banned_rule.dart';
import 'package:spendwise_lints/src/rules/drift_support.dart';
import 'package:spendwise_lints/src/rules/path_support.dart';

const _watchNames = {'watch', 'watchSingle', 'watchSingleOrNull'};

class BannedDroppedWatch extends BannedRule {
  BannedDroppedWatch()
    : super(
        'DATA-5',
        banned: 'a drift .watch() stream whose result is dropped',
        alternative: 'cancel it',
        description:
            'A drift watch() stream whose result is dropped keeps its query '
            'running with nothing left to cancel it.',
      );

  @override
  bool appliesTo(String path) => isTypeCheckedFile(path);

  @override
  void registerVisitors(RuleVisitorRegistry registry, RuleContext context) {
    registry.addMethodInvocation(this, _Visitor(this));
  }
}

bool _continuesChain(AstNode current) {
  final parent = current.parent;
  return switch (parent) {
    MethodInvocation() => parent.target == current,
    PropertyAccess() => parent.target == current,
    ParenthesizedExpression() => true,
    _ => false,
  };
}

AstNode _chainEnd(AstNode start) {
  var current = start;
  while (_continuesChain(current)) {
    current = current.parent!;
  }
  return current;
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (!_watchNames.contains(node.methodName.name)) return;
    if (!isDriftSelectable(node.realTarget?.staticType)) return;
    final end = _chainEnd(node);
    if (end.parent is ExpressionStatement) rule.reportAtNode(node);
  }
}
