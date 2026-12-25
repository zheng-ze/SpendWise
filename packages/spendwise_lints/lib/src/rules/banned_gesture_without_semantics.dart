import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:spendwise_lints/src/banned_rule.dart';
import 'package:spendwise_lints/src/rules/a11y_support.dart';
import 'package:spendwise_lints/src/rules/creation_support.dart';
import 'package:spendwise_lints/src/rules/path_support.dart';

const _gestureClasses = {'GestureDetector', 'InkWell'};

class BannedGestureWithoutSemantics extends BannedRule {
  BannedGestureWithoutSemantics()
    : super(
        'I18N-8',
        banned: 'GestureDetector and InkWell without Semantics',
        alternative: 'wrap in Semantics',
        plural: true,
        description:
            'A GestureDetector or InkWell with no Semantics and no text in '
            'its subtree is invisible to a screen reader.',
      );

  @override
  bool appliesTo(String path) => isUiProductionFile(path);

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
    if (!_gestureClasses.contains(creation.className)) return;
    if (_isDescribed(creation.node)) return;
    rule.reportAtNode(creation.head);
  }

  bool _isDescribed(Expression node) {
    final inSemantics = widgetAncestors(
      node,
    ).any((ancestor) => isCreationOf(ancestor, {semanticsClass}));
    return inSemantics || subtreeHas(node, isSemanticsOrText);
  }
}
