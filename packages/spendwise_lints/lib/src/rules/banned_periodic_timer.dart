import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:spendwise_lints/src/rules/money_support.dart';
import 'package:spendwise_lints/src/rules/widget_support.dart';

class BannedPeriodicTimer extends AnalysisRule {
  BannedPeriodicTimer()
    : super(
        name: 'life_9',
        description:
            'A periodic Timer drives frames at an unsynchronised rate and '
            'keeps running while the screen is hidden.',
      );

  static const LintCode code = LintCode(
    'life_9',
    'LIFE-9: Timer.periodic in UI code is banned',
    correctionMessage: 'Use a Ticker or an implicit animation.',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    final path = context.definingUnit.file.path;
    if (!isUiProductionFile(path)) return;
    registry.addInstanceCreationExpression(this, _Visitor(this));
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    final periodic = node.constructorName.name?.name == 'periodic';
    if (periodic && createdClassName(node) == 'Timer') {
      rule.reportAtNode(node.constructorName);
    }
  }
}
