import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:spendwise_lints/src/banned_rule.dart';
import 'package:spendwise_lints/src/rules/money_support.dart';
import 'package:spendwise_lints/src/rules/path_support.dart';

const _textSeams = [
  'app/lib/ui/format/',
  'app/lib/persistence/mappers/',
  'packages/domain/lib/src/accounting/decimal_text.dart',
];
const _bannedMethod = 'toString';

class BannedDecimalText extends BannedRule {
  BannedDecimalText()
    : super(
        'MONEY-7',
        banned:
            'Decimal.toString() and Decimal interpolation outside the format '
            'and mapper seams',
        alternative: 'use money_format.dart',
        plural: true,
        description:
            'Decimal.toString() and interpolating a Decimal print an '
            'unrounded, ungrouped figure.',
      );

  @override
  bool appliesTo(String path) =>
      isCheckedFile(path) && !pathInAny(path, _textSeams);

  @override
  void registerVisitors(RuleVisitorRegistry registry, RuleContext context) {
    final visitor = _Visitor(this);
    registry
      ..addMethodInvocation(this, visitor)
      ..addInterpolationExpression(this, visitor);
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

  @override
  void visitInterpolationExpression(InterpolationExpression node) {
    if (isMoneyType(node.expression.staticType)) rule.reportAtNode(node);
  }
}
