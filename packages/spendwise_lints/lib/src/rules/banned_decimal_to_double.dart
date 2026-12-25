import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:spendwise_lints/src/banned_rule.dart';
import 'package:spendwise_lints/src/rules/member_support.dart';
import 'package:spendwise_lints/src/rules/money_support.dart';
import 'package:spendwise_lints/src/rules/path_support.dart';

const _chartSeam = 'app/lib/ui/format/chart_value.dart';
const _bannedMethod = 'toDouble';

class BannedDecimalToDouble extends BannedRule {
  BannedDecimalToDouble()
    : super(
        'MONEY-3',
        banned: 'Decimal.toDouble() outside the chart helper',
        alternative:
            'use chartValue or chartRatio from '
            'app/lib/ui/format/chart_value.dart',
        description:
            'Decimal.toDouble() loses precision, so only the chart helper '
            'may convert money to a double.',
      );

  @override
  bool appliesTo(String path) =>
      isCheckedFile(path) && !path.endsWith(_chartSeam);

  @override
  void registerVisitors(RuleVisitorRegistry registry, RuleContext context) {
    registry.addSimpleIdentifier(this, _Visitor(this));
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (node.name != _bannedMethod) return;
    if (isMoneyType(memberReceiverType(node))) {
      rule.reportAtNode(accessOf(node));
    }
  }
}
