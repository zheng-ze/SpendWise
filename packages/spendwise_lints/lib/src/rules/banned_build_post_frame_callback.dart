import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:spendwise_lints/src/rules/lifecycle_support.dart';
import 'package:spendwise_lints/src/rules/money_support.dart';

const _callbackName = 'addPostFrameCallback';

class BannedBuildPostFrameCallback extends AnalysisRule {
  BannedBuildPostFrameCallback()
    : super(
        name: 'life_7',
        description:
            'A post-frame callback registered in build queues another '
            'callback on every rebuild.',
      );

  static const LintCode code = LintCode(
    'life_7',
    'LIFE-7: addPostFrameCallback inside build is banned',
    correctionMessage: 'Register it in initState.',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (!isProductionFile(context.definingUnit.file.path)) return;
    registry.addMethodInvocation(this, _Visitor(this));
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (node.methodName.name != _callbackName) return;
    if (isBuildPhase(node)) rule.reportAtNode(node.methodName);
  }
}
