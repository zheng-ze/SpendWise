import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:spendwise_lints/src/rules/a11y_support.dart';
import 'package:spendwise_lints/src/rules/money_support.dart';
import 'package:spendwise_lints/src/rules/widget_support.dart';

class BannedIconButtonWithoutTooltip extends AnalysisRule {
  BannedIconButtonWithoutTooltip()
    : super(
        name: 'i18n_6',
        description:
            'An IconButton without a tooltip has no accessible name for a '
            'screen reader.',
      );

  static const LintCode code = LintCode(
    'i18n_6',
    'I18N-6: IconButton without tooltip is banned',
    correctionMessage: 'Set tooltip.',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (!isUiProductionFile(context.definingUnit.file.path)) return;
    registry.addInstanceCreationExpression(this, _Visitor(this));
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    if (createdClassName(node) != iconButtonClass) return;
    if (isSetArgument(node.argumentList, tooltipArgument)) return;
    rule.reportAtNode(node.constructorName);
  }
}
