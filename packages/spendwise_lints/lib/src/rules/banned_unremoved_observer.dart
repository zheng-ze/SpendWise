import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:spendwise_lints/src/rules/lifecycle_support.dart';
import 'package:spendwise_lints/src/rules/money_support.dart';

const _addName = 'addObserver';
const _removeName = 'removeObserver';
const _bindingName = 'WidgetsBinding';

class BannedUnremovedObserver extends AnalysisRule {
  BannedUnremovedObserver()
    : super(
        name: 'life_8',
        description:
            'A WidgetsBindingObserver that is never removed keeps its owner '
            'alive and receives callbacks after disposal.',
      );

  static const LintCode code = LintCode(
    'life_8',
    'LIFE-8: a WidgetsBindingObserver that is never removed is banned',
    correctionMessage: 'Remove it in dispose.',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (!isProductionFile(context.definingUnit.file.path)) return;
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
