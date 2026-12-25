import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/type_system.dart';
import 'package:spendwise_lints/src/banned_rule.dart';
import 'package:spendwise_lints/src/rules/path_support.dart';
import 'package:spendwise_lints/src/rules/string_support.dart';

const _toStringMethod = 'toString';

class BannedNullableText extends BannedRule {
  BannedNullableText()
    : super(
        'STR-4',
        banned: 'interpolating a nullable value and toString() on one',
        alternative: 'handle the null case',
        plural: true,
        description:
            'Interpolating a nullable value or calling toString() on one '
            'prints the word null.',
      );

  @override
  bool appliesTo(String path) => isTypeCheckedFile(path);

  @override
  void registerVisitors(RuleVisitorRegistry registry, RuleContext context) {
    final visitor = _Visitor(this, context.typeSystem);
    registry
      ..addInterpolationExpression(this, visitor)
      ..addMethodInvocation(this, visitor);
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule, this.typeSystem);

  final AnalysisRule rule;
  final TypeSystem typeSystem;

  @override
  void visitInterpolationExpression(InterpolationExpression node) {
    final type = node.expression.staticType;
    if (isNullableType(typeSystem, type)) rule.reportAtNode(node);
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (node.methodName.name != _toStringMethod || node.isNullAware) return;
    final type = node.realTarget?.staticType;
    if (isNullableType(typeSystem, type)) rule.reportAtNode(node);
  }
}
