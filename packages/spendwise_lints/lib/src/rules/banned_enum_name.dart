import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/error/error.dart';
import 'package:spendwise_lints/src/rules/enum_support.dart';

const _bannedName = 'name';
const _bannedLookup = 'byName';

class BannedEnumName extends AnalysisRule {
  BannedEnumName()
    : super(
        name: 'enum_2',
        description:
            'Enum.name, values.byName and values[...] change when a value is '
            'renamed or reordered.',
      );

  static const LintCode code = LintCode(
    'enum_2',
    'ENUM-2: .name, values.byName and values[...] in persistence mappers, settings and domain are banned',
    correctionMessage: 'Use the explicit code and fromCode.',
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
    registry.addPrefixedIdentifier(this, visitor);
    registry.addPropertyAccess(this, visitor);
    registry.addMethodInvocation(this, visitor);
    registry.addIndexExpression(this, visitor);
  }
}

class _Visitor extends EnumMemberVisitor {
  _Visitor(AnalysisRule rule) : super(rule, _bannedName);

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (node.methodName.name != _bannedLookup) return;
    if (isEnumIterable(node.realTarget?.staticType)) rule.reportAtNode(node);
  }

  @override
  void visitIndexExpression(IndexExpression node) {
    if (isValuesList(node.realTarget)) rule.reportAtNode(node);
  }
}
