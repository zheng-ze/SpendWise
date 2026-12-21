import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:spendwise_lints/src/rules/money_support.dart';

const _chartSeam = 'app/lib/ui/format/chart_value.dart';
const _bannedMethod = 'toDouble';

class BannedDecimalToDouble extends AnalysisRule {
  BannedDecimalToDouble()
    : super(
        name: 'money_3',
        description:
            'Decimal.toDouble() loses precision, so only the chart helper '
            'may convert money to a double.',
      );

  static const LintCode code = LintCode(
    'money_3',
    'MONEY-3: Decimal.toDouble() is banned outside the chart helper',
    correctionMessage:
        'Use chartValue or chartRatio from '
        'app/lib/ui/format/chart_value.dart.',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    final path = context.definingUnit.file.path;
    if (!isCheckedFile(path) || path.endsWith(_chartSeam)) return;
    registry.addMethodInvocation(this, _Visitor(this));
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (node.methodName.name != _bannedMethod) return;
    if (isMoneyType(node.realTarget?.staticType)) rule.reportAtNode(node);
  }
}
