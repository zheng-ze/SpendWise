import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:spendwise_lints/src/banned_rule.dart';
import 'package:spendwise_lints/src/rules/a11y_support.dart';
import 'package:spendwise_lints/src/rules/ast_support.dart';
import 'package:spendwise_lints/src/rules/creation_support.dart';
import 'package:spendwise_lints/src/rules/path_support.dart';

class BannedIconButtonWithoutTooltip extends BannedRule {
  BannedIconButtonWithoutTooltip()
    : super(
        'I18N-6',
        banned: 'IconButton without tooltip',
        alternative: 'set tooltip',
        description:
            'An IconButton without a tooltip has no accessible name for a '
            'screen reader.',
      );

  @override
  bool appliesTo(String path) => isUiProductionFile(path);

  @override
  void registerVisitors(RuleVisitorRegistry registry, RuleContext context) {
    _Visitor(this).register(registry, this);
  }
}

class _Visitor extends CreationVisitor {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitCreation(Creation creation) {
    if (creation.className != iconButtonClass) return;
    if (isSetArgument(creation.arguments, tooltipArgument)) return;
    rule.reportAtNode(creation.head);
  }
}
