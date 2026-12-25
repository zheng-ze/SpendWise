import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:spendwise_lints/src/banned_rule.dart';
import 'package:spendwise_lints/src/rules/lifecycle_support.dart';

const _addName = 'addObserver';
const _removeName = 'removeObserver';
const _bindingName = 'WidgetsBinding';

class BannedUnremovedObserver extends BannedRule {
  BannedUnremovedObserver()
    : super(
        'LIFE-8',
        banned: 'a WidgetsBindingObserver that is never removed',
        alternative: 'remove it in dispose',
        description:
            'A WidgetsBindingObserver that is never removed keeps its owner '
            'alive and receives callbacks after disposal.',
      );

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
    if (node.methodName.name != _addName) return;
    if (typeName(node.realTarget?.staticType) != _bindingName) return;
    final cls = node.thisOrAncestorOfType<ClassDeclaration>();
    if (cls == null) return;
    final removals = callsInMethod(cls, disposeName, {_removeName});
    if (removals.isEmpty) rule.reportAtNode(node.methodName);
  }
}
