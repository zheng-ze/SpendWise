import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:spendwise_lints/src/rules/money_support.dart';
import 'package:spendwise_lints/src/rules/riverpod_support.dart';

const _watchName = 'watch';
const _listenName = 'listen';

class BannedRefWatchOutsideBuild extends AnalysisRule {
  BannedRefWatchOutsideBuild()
    : super(
        name: 'river_5',
        description:
            'ref.watch and ref.listen subscribe on every call, so outside '
            'build they leak subscriptions and rebuild at the wrong time.',
      );

  static const LintCode code = LintCode(
    'river_5',
    'RIVER-5: ref.watch and ref.listen outside build are banned',
    correctionMessage: 'Use ref.read in callbacks.',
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
    final subscribes =
        isRefCall(node, _watchName) || isRefCall(node, _listenName);
    if (subscribes && !isReactiveBody(node)) rule.reportAtNode(node.methodName);
  }
}
