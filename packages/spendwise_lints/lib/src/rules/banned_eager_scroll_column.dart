import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/error/error.dart';
import 'package:spendwise_lints/src/rules/creation_support.dart';
import 'package:spendwise_lints/src/rules/money_support.dart';
import 'package:spendwise_lints/src/rules/widget_support.dart';

const _scrollView = 'SingleChildScrollView';
const _column = 'Column';
const _childArgument = 'child';
const _childrenArgument = 'children';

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
    _Visitor(this).register(registry, this);
  }
}

Creation? _scrolledColumn(Expression? child, Set<Expression> visited) {
  if (child == null || !visited.add(child)) return null;
  final creation = creationOf(child);
  if (creation == null) {
    return _scrolledColumn(finalLocalInitializer(child), visited);
  }
  if (creation.className == _column) return creation;
  final inner = namedArgumentOf(creation.arguments, _childArgument);
  return _scrolledColumn(inner, visited);
}

class _Visitor extends CreationVisitor {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitCreation(Creation creation) {
    if (creation.className != _scrollView || isHorizontal(creation)) return;
    final child = namedArgumentOf(creation.arguments, _childArgument);
    final column = _scrolledColumn(child, {});
    if (column == null) return;
    final children = namedArgumentOf(column.arguments, _childrenArgument);
    if (children == null || !isDynamicChildren(children)) return;
    rule.reportAtNode(column.head);
  }
}
