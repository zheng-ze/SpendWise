import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:spendwise_lints/src/rules/money_support.dart';
import 'package:spendwise_lints/src/rules/widget_support.dart';

const _scrollView = 'SingleChildScrollView';
const _column = 'Column';
const _horizontal = 'horizontal';

class BannedEagerScrollColumn extends AnalysisRule {
  BannedEagerScrollColumn()
    : super(
        name: 'widg_10',
        description:
            'A Column of dynamic children inside a vertical '
            'SingleChildScrollView builds every child at once.',
      );

  static const LintCode code = LintCode(
    'widg_10',
    'WIDG-10: a dynamic Column inside SingleChildScrollView is banned',
    correctionMessage:
        'Use ListView.builder or a CustomScrollView with slivers.',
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

bool _isHorizontal(InstanceCreationExpression scrollView) {
  final axis = namedArgumentOf(scrollView.argumentList, 'scrollDirection');
  return axis != null && axis.toSource().endsWith(_horizontal);
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    if (createdClassName(node) != _scrollView || _isHorizontal(node)) return;
    final child = namedArgumentOf(node.argumentList, 'child');
    if (child is! InstanceCreationExpression) return;
    if (createdClassName(child) != _column) return;
    final children = namedArgumentOf(child.argumentList, 'children');
    if (children == null || !isDynamicChildren(children)) return;
    rule.reportAtNode(child.constructorName);
  }
}
