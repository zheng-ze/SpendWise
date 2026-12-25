import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:spendwise_lints/src/banned_rule.dart';
import 'package:spendwise_lints/src/rules/creation_support.dart';
import 'package:spendwise_lints/src/rules/widget_support.dart';

const _scrollables = {
  'ListView',
  'GridView',
  'SingleChildScrollView',
  'CustomScrollView',
  'ReorderableListView',
};

class BannedNestedScrollable extends BannedRule {
  BannedNestedScrollable()
    : super(
        'WIDG-5',
        banned: 'scrollable nested in a scrollable on the same axis',
        alternative: 'use one CustomScrollView with slivers',
        description:
            'A scrollable inside a scrollable on the same axis gets unbounded '
            'height, forces shrinkWrap and competes for the same gestures.',
      );

  @override
  void registerVisitors(RuleVisitorRegistry registry, RuleContext context) {
    _Visitor(this).register(registry, this);
  }
}

bool _isScrollable(Creation creation) =>
    _scrollables.contains(creation.className);

bool _leavesLayout(AstNode node) =>
    node is FunctionDeclaration ||
    node is MethodDeclaration ||
    node is FunctionExpression && !isBuilderFunction(node);

Iterable<Creation> _enclosingScrollables(AstNode node) sync* {
  for (var parent = node.parent; parent != null; parent = parent.parent) {
    if (_leavesLayout(parent)) return;
    final creation = creationOf(parent);
    if (creation != null && _isScrollable(creation)) yield creation;
  }
}

class _Visitor extends CreationVisitor {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitCreation(Creation creation) {
    if (!_isScrollable(creation)) return;
    final horizontal = isHorizontal(creation);
    final sameAxis = _enclosingScrollables(
      creation.node,
    ).any((outer) => isHorizontal(outer) == horizontal);
    if (sameAxis) rule.reportAtNode(creation.head);
  }
}
