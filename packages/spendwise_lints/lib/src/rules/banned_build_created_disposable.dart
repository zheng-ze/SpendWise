import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:spendwise_lints/src/banned_rule.dart';
import 'package:spendwise_lints/src/rules/creation_support.dart';
import 'package:spendwise_lints/src/rules/lifecycle_support.dart';

class BannedBuildCreatedDisposable extends BannedRule {
  BannedBuildCreatedDisposable()
    : super(
        'LIFE-1',
        banned:
            'TextEditingController, FocusNode, AnimationController, Timer or '
            'subscription created inside build',
        alternative: 'create it in State and dispose it',
        description:
            'A controller, focus node, timer or subscription created in build '
            'is recreated on every rebuild and never disposed.',
      );

  @override
  void registerVisitors(RuleVisitorRegistry registry, RuleContext context) {
    final visitor = _Visitor(this)..register(registry, this);
    registry.addMethodInvocation(this, visitor);
  }
}

class _Visitor extends CreationVisitor {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitCreation(Creation creation) {
    if (!isDisposableType(creation.type)) return;
    if (isBuildPhase(creation.node)) rule.reportAtNode(creation.head);
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (isStreamListen(node) && isBuildPhase(node)) {
      rule.reportAtNode(node.methodName);
    }
  }
}
