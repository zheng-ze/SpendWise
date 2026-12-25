import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/error/error.dart';
import 'package:spendwise_lints/src/rules/creation_support.dart';
import 'package:spendwise_lints/src/rules/money_support.dart';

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
    _Visitor(this).register(registry, this);
  }
}

class _Visitor extends CreationVisitor {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitCreation(Creation creation) {
    if (creation.name != 'periodic' || creation.className != 'Timer') return;
    rule.reportAtNode(creation.head);
  }
}
