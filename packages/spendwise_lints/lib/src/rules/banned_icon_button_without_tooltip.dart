import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/error/error.dart';
import 'package:spendwise_lints/src/rules/a11y_support.dart';
import 'package:spendwise_lints/src/rules/creation_support.dart';
import 'package:spendwise_lints/src/rules/money_support.dart';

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
