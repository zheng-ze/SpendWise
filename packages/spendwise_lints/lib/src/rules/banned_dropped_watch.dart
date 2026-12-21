import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:spendwise_lints/src/rules/drift_support.dart';
import 'package:spendwise_lints/src/rules/type_support.dart';

const _watchNames = {'watch', 'watchSingle', 'watchSingleOrNull'};

class BannedDroppedWatch extends AnalysisRule {
  BannedDroppedWatch()
    : super(
        name: 'data_5',
        description:
            'A drift watch() stream whose result is dropped keeps its query '
            'running with nothing left to cancel it.',
      );

  static const LintCode code = LintCode(
    'data_5',
    'DATA-5: a drift .watch() stream that is never cancelled is banned',
    correctionMessage: 'Cancel it.',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (!isTypeCheckedFile(context.definingUnit.file.path)) return;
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
