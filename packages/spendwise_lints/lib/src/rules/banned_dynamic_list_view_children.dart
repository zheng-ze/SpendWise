import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:spendwise_lints/src/rules/money_support.dart';
import 'package:spendwise_lints/src/rules/widget_support.dart';

const _listView = 'ListView';
const _childrenArgument = 'children';

class BannedDynamicListViewChildren extends AnalysisRule {
  BannedDynamicListViewChildren()
    : super(
        name: 'widg_4',
        description:
            'ListView(children: ...) builds every child at once, so a list '
            'that grows with the data loses laziness.',
      );

  static const LintCode code = LintCode(
    'widg_4',
    'WIDG-4: ListView(children: ...) over dynamic children is banned',
    correctionMessage: 'Use ListView.builder.',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (!isProductionFile(context.definingUnit.file.path)) return;
    registry.addInstanceCreationExpression(this, _Visitor(this));
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    if (createdClassName(node) != _listView) return;
    if (node.constructorName.name != null) return;
    final children = namedArgumentOf(node.argumentList, _childrenArgument);
    if (children == null || !isDynamicChildren(children)) return;
    rule.reportAtNode(node.constructorName);
  }
}
