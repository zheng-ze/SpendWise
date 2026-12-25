import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:spendwise_lints/src/banned_rule.dart';
import 'package:spendwise_lints/src/rules/ast_support.dart';
import 'package:spendwise_lints/src/rules/creation_support.dart';
import 'package:spendwise_lints/src/rules/widget_support.dart';

const _listView = 'ListView';
const _childrenArgument = 'children';

class BannedDynamicListViewChildren extends BannedRule {
  BannedDynamicListViewChildren()
    : super(
        'WIDG-4',
        banned: 'ListView(children: ...) over dynamic children',
        alternative: 'use ListView.builder',
        description:
            'ListView(children: ...) builds every child at once, so a list '
            'that grows with the data loses laziness.',
      );

  @override
  void registerVisitors(RuleVisitorRegistry registry, RuleContext context) {
    _Visitor(this).register(registry, this);
  }
}

class _Visitor extends CreationVisitor {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitCreation(Creation creation) {
    if (creation.className != _listView || creation.name != null) return;
    final children = namedArgumentOf(creation.arguments, _childrenArgument);
    if (children == null || !isDynamicChildren(children)) return;
    rule.reportAtNode(creation.head);
  }
}
