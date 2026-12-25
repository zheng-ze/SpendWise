import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:spendwise_lints/src/banned_rule.dart';
import 'package:spendwise_lints/src/rules/ast_support.dart';
import 'package:spendwise_lints/src/rules/riverpod_support.dart';

const _readName = 'read';
const _notifierName = 'notifier';

class BannedRefReadInBuild extends BannedRule {
  BannedRefReadInBuild()
    : super(
        'RIVER-6',
        banned: 'ref.read inside build',
        alternative: 'use ref.watch',
        description:
            'ref.read in build reads once and never rebuilds when the value '
            'changes, so the widget or provider shows stale data.',
      );

  @override
  void registerVisitors(RuleVisitorRegistry registry, RuleContext context) {
    registry.addMethodInvocation(this, _Visitor(this));
  }
}

bool _isNotifierAccess(Expression? expression) =>
    memberAccess(expression)?.$2.name == _notifierName;

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (!isRefCall(node, _readName)) return;
    if (!isReactiveBody(node)) return;
    final provider =
        node.argumentList.arguments.firstOrNull?.argumentExpression;
    if (_isNotifierAccess(provider)) return;
    rule.reportAtNode(node.methodName);
  }
}
