import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

import 'lifecycle_support.dart';
import 'money_support.dart';
import 'widget_support.dart';

const _listenName = 'listen';
const _subscriptionName = 'StreamSubscription';

class BannedBuildCreatedDisposable extends AnalysisRule {
  BannedBuildCreatedDisposable()
    : super(
        name: 'life_1',
        description:
            'A controller, focus node, timer or subscription created in build '
            'is recreated on every rebuild and never disposed.',
      );

  static const LintCode code = LintCode(
    'life_1',
    'LIFE-1: a TextEditingController, FocusNode, AnimationController, Timer '
        'or subscription created inside build is banned',
    correctionMessage: 'Create it in State and dispose it.',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (!isProductionFile(context.definingUnit.file.path)) return;
    final visitor = _Visitor(this);
    registry.addInstanceCreationExpression(this, visitor);
    registry.addMethodInvocation(this, visitor);
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    if (!disposableTypes.contains(createdClassName(node))) return;
    if (isBuildPhase(node)) rule.reportAtNode(node.constructorName);
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (node.methodName.name != _listenName) return;
    if (typeName(node.staticType) != _subscriptionName) return;
    if (isBuildPhase(node)) rule.reportAtNode(node.methodName);
  }
}
