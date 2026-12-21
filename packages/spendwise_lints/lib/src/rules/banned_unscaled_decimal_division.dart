import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:spendwise_lints/src/rules/money_support.dart';

const _scaledConversion = 'toDecimal';
const _scaleArgument = 'scaleOnInfinitePrecision';

class BannedUnscaledDecimalDivision extends AnalysisRule {
  BannedUnscaledDecimalDivision()
    : super(
        name: 'money_6',
        description:
            'Decimal division returns an exact Rational, which cannot be '
            'shown or stored until it is given a scale.',
      );

  static const LintCode code = LintCode(
    'money_6',
    'MONEY-6: Decimal division without an explicit scale is banned',
    correctionMessage: 'Use toDecimal(scaleOnInfinitePrecision: ...).',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (!isCheckedFile(context.definingUnit.file.path)) return;
    registry.addBinaryExpression(this, _Visitor(this));
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitBinaryExpression(BinaryExpression node) {
    if (node.operator.type != TokenType.SLASH) return;
    if (!isMoneyType(node.leftOperand.staticType)) return;
    if (!_isScaled(node)) rule.reportAtNode(node);
  }

  bool _isScaled(Expression division) {
    var current = division.parent;
    while (current is ParenthesizedExpression) {
      current = current.parent;
    }
    return current is MethodInvocation &&
        current.methodName.name == _scaledConversion &&
        hasNamedArgument(current, _scaleArgument);
  }
}
