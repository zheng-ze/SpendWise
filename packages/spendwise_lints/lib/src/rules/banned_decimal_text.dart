import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:spendwise_lints/src/rules/money_support.dart';

const _textSeams = [
  'app/lib/ui/format/',
  'app/lib/persistence/mappers/',
  'packages/domain/lib/src/accounting/decimal_text.dart',
];
const _bannedMethod = 'toString';

class BannedDecimalText extends AnalysisRule {
  BannedDecimalText()
    : super(
        name: 'money_7',
        description:
            'Decimal.toString() and interpolating a Decimal print an '
            'unrounded, ungrouped figure.',
      );

  static const LintCode code = LintCode(
    'money_7',
    'MONEY-7: Decimal.toString() and Decimal interpolation are banned',
    correctionMessage: 'Use money_format.dart.',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    final path = context.definingUnit.file.path;
    if (!isCheckedFile(path) || pathInAny(path, _textSeams)) return;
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
