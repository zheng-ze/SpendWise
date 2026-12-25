import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:spendwise_lints/src/banned_rule.dart';
import 'package:spendwise_lints/src/rules/riverpod_support.dart';

const _watchName = 'watch';
const _listenName = 'listen';

class BannedRefWatchOutsideBuild extends BannedRule {
  BannedRefWatchOutsideBuild()
    : super(
        'RIVER-5',
        banned: 'ref.watch and ref.listen outside build',
        alternative: 'use ref.read in callbacks',
        plural: true,
        description:
            'ref.watch and ref.listen subscribe on every call, so outside '
            'build they leak subscriptions and rebuild at the wrong time.',
      );

  @override
  void registerVisitors(RuleVisitorRegistry registry, RuleContext context) {
    registry.addMethodInvocation(this, _Visitor(this));
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final subscribes =
        isRefCall(node, _watchName) || isRefCall(node, _listenName);
    if (subscribes && !isReactiveBody(node)) rule.reportAtNode(node.methodName);
  }
}
