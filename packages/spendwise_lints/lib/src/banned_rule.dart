import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/error/error.dart';
import 'package:spendwise_lints/src/rules/path_support.dart';

abstract class BannedRule extends AnalysisRule {
  BannedRule(
    this.id, {
    required this.banned,
    required this.alternative,
    required super.description,
    this.plural = false,
  }) : super(name: id.toLowerCase().replaceAll('-', '_'));

  final String id;
  final String banned;
  final String alternative;
  final bool plural;

  @override
  late final LintCode diagnosticCode = LintCode(
    name,
    '$id: $banned ${plural ? 'are' : 'is'} banned',
    correctionMessage:
        '${alternative[0].toUpperCase()}${alternative.substring(1)}.',
  );

  bool appliesTo(String path) => isProductionFile(path);

  void registerVisitors(RuleVisitorRegistry registry, RuleContext context);

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (!appliesTo(context.definingUnit.file.path)) return;
    registerVisitors(registry, context);
  }
}
