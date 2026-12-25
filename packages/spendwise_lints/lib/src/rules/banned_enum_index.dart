import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:spendwise_lints/src/banned_rule.dart';
import 'package:spendwise_lints/src/rules/enum_support.dart';
import 'package:spendwise_lints/src/rules/path_support.dart';

const _bannedName = 'index';
const _positionLookups = {'indexOf', 'lastIndexOf'};

class BannedEnumIndex extends BannedRule {
  BannedEnumIndex()
    : super(
        'ENUM-1',
        banned:
            '.index and values.indexOf on an enum in persistence mappers, '
            'settings and domain',
        alternative: 'use the explicit code',
        plural: true,
        description:
            'Enum.index changes when a value is reordered, so a stored index '
            'corrupts data.',
      );

  @override
  bool appliesTo(String path) => isCodedEnumFile(path);

  @override
  void registerVisitors(RuleVisitorRegistry registry, RuleContext context) {
    final visitor = _Visitor(this);
    registry
      ..addSimpleIdentifier(this, visitor)
      ..addPatternField(this, visitor)
      ..addMethodInvocation(this, visitor);
  }
}

class _Visitor extends EnumMemberVisitor {
  _Visitor(AnalysisRule rule) : super(rule, _bannedName);

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (!_positionLookups.contains(node.methodName.name)) return;
    if (isValuesList(node.realTarget)) rule.reportAtNode(node);
  }
}
