import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

import 'money_support.dart';
import 'widget_support.dart';

const _scrollables = {
  'ListView',
  'GridView',
  'SingleChildScrollView',
  'CustomScrollView',
  'ReorderableListView',
};
const _directionArgument = 'scrollDirection';
const _horizontal = 'horizontal';

class BannedNestedScrollable extends AnalysisRule {
  BannedNestedScrollable()
    : super(
        name: 'widg_5',
        description:
            'A scrollable inside a scrollable on the same axis gets unbounded '
            'height, forces shrinkWrap and competes for the same gestures.',
      );

  static const LintCode code = LintCode(
    'widg_5',
    'WIDG-5: a scrollable nested in a scrollable on the same axis is banned',
    correctionMessage: 'Use one CustomScrollView with slivers.',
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

bool _isScrollable(InstanceCreationExpression node) =>
    _scrollables.contains(createdClassName(node));

bool _isHorizontal(InstanceCreationExpression node) {
  final direction = namedArgumentOf(node.argumentList, _directionArgument);
  return direction is PrefixedIdentifier &&
      direction.identifier.name == _horizontal;
}

/// Walks up the widget expression, through callbacks, to the declaration.
Iterable<InstanceCreationExpression> _enclosingScrollables(AstNode node) sync* {
  for (var parent = node.parent; parent != null; parent = parent.parent) {
    if (parent is FunctionDeclaration || parent is MethodDeclaration) return;
    if (parent is InstanceCreationExpression && _isScrollable(parent)) {
      yield parent;
    }
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    if (!_isScrollable(node)) return;
    final horizontal = _isHorizontal(node);
    final sameAxis = _enclosingScrollables(
      node,
    ).any((outer) => _isHorizontal(outer) == horizontal);
    if (sameAxis) rule.reportAtNode(node.constructorName);
  }
}
