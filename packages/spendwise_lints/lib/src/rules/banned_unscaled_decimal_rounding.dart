import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:spendwise_lints/src/rules/money_support.dart';

const _scaledMethods = {'round', 'floor', 'ceil', 'truncate'};
const _scaleArgument = 'scale';
const _bigIntMethod = 'toBigInt';
const _intMethod = 'toInt';
const _wholeUnitSeam = 'packages/domain/lib/src/accounting/decimal_math.dart';

class BannedUnscaledDecimalRounding extends AnalysisRule {
  BannedUnscaledDecimalRounding()
    : super(
        name: 'money_5',
        description:
            'Decimal rounding without a scale and toBigInt().toInt() '
            'truncate money silently.',
      );

  static const LintCode code = LintCode(
    'money_5',
    'MONEY-5: unscaled Decimal rounding and toInt truncation are banned',
    correctionMessage:
        'Use roundWhole, floorWhole, ceilWhole or a non-zero scale.',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    final path = context.definingUnit.file.path;
    if (!isCheckedFile(path) || path.endsWith(_wholeUnitSeam)) return;
    registry.addMethodInvocation(this, _Visitor(this));
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final name = node.methodName.name;
    final target = node.realTarget;
    if (_scaledMethods.contains(name) && isMoneyType(target?.staticType)) {
      if (!hasNamedArgument(node, _scaleArgument)) rule.reportAtNode(node);
      return;
    }
    if (name == _intMethod && _isDecimalToBigInt(target)) {
      rule.reportAtNode(node);
    }
  }

  bool _isDecimalToBigInt(Expression? target) =>
      target is MethodInvocation &&
      target.methodName.name == _bigIntMethod &&
      isMoneyType(target.realTarget?.staticType);
}
