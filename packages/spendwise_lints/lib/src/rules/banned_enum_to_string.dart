import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:spendwise_lints/src/rules/enum_support.dart';
import 'package:spendwise_lints/src/rules/member_support.dart';

const _bannedMethod = 'toString';

class BannedEnumToString extends AnalysisRule {
  BannedEnumToString()
    : super(
        name: 'enum_3',
        description:
            'Enum.toString() and interpolating an enum print the value name, '
            'which changes when a value is renamed.',
      );

  static const LintCode code = LintCode(
    'enum_3',
    'ENUM-3: enum.toString() and enum interpolation in persistence mappers, settings and domain are banned',
    correctionMessage: 'Use the explicit code.',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (!isCodedEnumFile(context.definingUnit.file.path)) return;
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
    final type = memberReceiverType(node.methodName);
    if (isEnumType(type)) rule.reportAtNode(node);
  }

  @override
  void visitInterpolationExpression(InterpolationExpression node) {
    if (isEnumType(node.expression.staticType)) rule.reportAtNode(node);
  }
}
