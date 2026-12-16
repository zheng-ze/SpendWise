import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

const canaryMethodName = 'canaryBanned';

class CanaryRule extends AnalysisRule {
  CanaryRule()
    : super(
        name: 'spendwise_canary',
        description: 'Test-only rule proving the plugin harness reports.',
      );

  static const LintCode code = LintCode(
    'spendwise_canary',
    'canaryBanned() is banned',
    correctionMessage: 'Call canaryAllowed() instead.',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    registry.addMethodInvocation(this, _CanaryVisitor(this));
  }
}

class _CanaryVisitor extends SimpleAstVisitor<void> {
  _CanaryVisitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (node.methodName.name == canaryMethodName) rule.reportAtNode(node);
  }
}
