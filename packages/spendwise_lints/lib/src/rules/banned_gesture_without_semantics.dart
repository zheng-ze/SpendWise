import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:spendwise_lints/src/rules/a11y_support.dart';
import 'package:spendwise_lints/src/rules/money_support.dart';

const _gestureClasses = {'GestureDetector', 'InkWell'};

class BannedGestureWithoutSemantics extends AnalysisRule {
  BannedGestureWithoutSemantics()
    : super(
        name: 'i18n_8',
        description:
            'A GestureDetector or InkWell with no Semantics and no text in '
            'its subtree is invisible to a screen reader.',
      );

  static const LintCode code = LintCode(
    'i18n_8',
    'I18N-8: GestureDetector and InkWell without Semantics are banned',
    correctionMessage: 'Wrap in Semantics.',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (!isUiProductionFile(context.definingUnit.file.path)) return;
    registry.addInstanceCreationExpression(this, _Visitor(this));
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    if (!isCreationOf(node, _gestureClasses)) return;
    if (_isDescribed(node)) return;
    rule.reportAtNode(node.constructorName);
  }

  bool _isDescribed(InstanceCreationExpression node) {
    final inSemantics = widgetAncestors(
      node,
    ).any((ancestor) => isCreationOf(ancestor, {semanticsClass}));
    return inSemantics || subtreeHas(node, isSemanticsOrText);
  }
}
