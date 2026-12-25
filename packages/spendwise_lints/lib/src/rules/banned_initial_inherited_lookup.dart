import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:spendwise_lints/src/banned_rule.dart';
import 'package:spendwise_lints/src/rules/lifecycle_support.dart';

const _dependNames = {
  'dependOnInheritedWidgetOfExactType',
  'dependOnInheritedElement',
};
final _lookupName = RegExp(r'^(maybe)?[a-z]\w*Of$|^of$');

class BannedInitialInheritedLookup extends BannedRule {
  BannedInitialInheritedLookup()
    : super(
        'LIFE-4',
        banned:
            'Theme.of, MediaQuery.of and other inherited lookups in initState',
        alternative: 'use didChangeDependencies',
        plural: true,
        description:
            'An inherited lookup in initState throws or reads a stale value '
            'because the element is not yet attached to its ancestors.',
      );

  @override
  void registerVisitors(RuleVisitorRegistry registry, RuleContext context) {
    registry.addMethodInvocation(this, _Visitor(this));
  }
}

bool _isLookup(MethodInvocation node) {
  final name = node.methodName.name;
  if (_dependNames.contains(name)) return true;
  if (!_lookupName.hasMatch(name)) return false;
  final arguments = node.argumentList.arguments;
  return arguments.any(
    (argument) => isBuildContextType(argument.argumentExpression.staticType),
  );
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (!isDirectlyIn(node, initStateName) || !_isLookup(node)) return;
    final cls = node.thisOrAncestorOfType<ClassDeclaration>();
    if (cls != null && isStateClass(cls)) rule.reportAtNode(node.methodName);
  }
}
