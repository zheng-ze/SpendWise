import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:spendwise_lints/src/banned_rule.dart';
import 'package:spendwise_lints/src/rules/enum_support.dart';
import 'package:spendwise_lints/src/rules/path_support.dart';

const _bannedName = 'name';
const _nameLookup = 'byName';
const _positionLookup = 'elementAt';

class BannedEnumName extends BannedRule {
  BannedEnumName()
    : super(
        'ENUM-2',
        banned:
            '.name, values.byName, values[...] and values.elementAt on an '
            'enum in persistence mappers, settings and domain',
        alternative: 'use the explicit code and fromCode',
        plural: true,
        description:
            'Enum.name, values.byName and values[...] change when a value is '
            'renamed or reordered.',
      );

  @override
  bool appliesTo(String path) => isCodedEnumFile(path);

  @override
  void registerVisitors(RuleVisitorRegistry registry, RuleContext context) {
    final visitor = _Visitor(this);
    registry
      ..addSimpleIdentifier(this, visitor)
      ..addPatternField(this, visitor)
      ..addMethodInvocation(this, visitor)
      ..addIndexExpression(this, visitor);
  }
}

class _Visitor extends EnumMemberVisitor {
  _Visitor(AnalysisRule rule) : super(rule, _bannedName);

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final name = node.methodName.name;
    final target = node.realTarget;
    final byName = name == _nameLookup && isEnumIterable(target?.staticType);
    final byPosition = name == _positionLookup && isValuesList(target);
    if (byName || byPosition) rule.reportAtNode(node);
  }

  @override
  void visitIndexExpression(IndexExpression node) {
    if (isValuesList(node.realTarget)) rule.reportAtNode(node);
  }
}
