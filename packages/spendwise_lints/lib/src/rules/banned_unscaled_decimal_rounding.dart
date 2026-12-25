import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:spendwise_lints/src/banned_rule.dart';
import 'package:spendwise_lints/src/rules/ast_support.dart';
import 'package:spendwise_lints/src/rules/member_support.dart';
import 'package:spendwise_lints/src/rules/money_support.dart';
import 'package:spendwise_lints/src/rules/path_support.dart';

const _scaledMethods = {'round', 'floor', 'ceil', 'truncate'};
const _scaleArgument = 'scale';
const _bigIntMethod = 'toBigInt';
const _intMethod = 'toInt';
const _wholeUnitSeam = 'packages/domain/lib/src/accounting/decimal_math.dart';

class BannedUnscaledDecimalRounding extends BannedRule {
  BannedUnscaledDecimalRounding()
    : super(
        'MONEY-5',
        banned: 'unscaled Decimal rounding and toInt truncation',
        alternative:
            'use roundWhole, floorWhole, ceilWhole or Decimal.round(scale: '
            '...)',
        plural: true,
        description:
            'Decimal rounding without a scale and toBigInt().toInt() '
            'truncate money silently.',
      );

  @override
  bool appliesTo(String path) =>
      isCheckedFile(path) && !path.endsWith(_wholeUnitSeam);

  @override
  void registerVisitors(RuleVisitorRegistry registry, RuleContext context) {
    registry.addMethodInvocation(this, _Visitor(this));
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final name = node.methodName.name;
    if (_scaledMethods.contains(name) && _isOnMoney(node)) {
      if (!hasNamedArgument(node, _scaleArgument)) rule.reportAtNode(node);
      return;
    }
    if (name == _intMethod && _isDecimalToBigInt(node.realTarget)) {
      rule.reportAtNode(node);
    }
  }

  bool _isOnMoney(MethodInvocation node) =>
      isMoneyType(memberReceiverType(node.methodName));

  bool _isDecimalToBigInt(Expression? target) {
    if (target == null) return false;
    final source = target.unParenthesized;
    return source is MethodInvocation &&
        source.methodName.name == _bigIntMethod &&
        _isOnMoney(source);
  }
}
