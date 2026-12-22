import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:spendwise_lints/src/rules/a11y_support.dart';
import 'package:spendwise_lints/src/rules/money_support.dart';

const _glyphClasses = {'Icon', 'Image'};
const Set<String> _labellingClasses = {semanticsClass, tooltipClass};
const Set<String> _tappableClasses = {
  'GestureDetector',
  'InkWell',
  'InkResponse',
  iconButtonClass,
  'TextButton',
  'ElevatedButton',
  'OutlinedButton',
  'FilledButton',
};

class BannedUnlabelledTappableIcon extends AnalysisRule {
  BannedUnlabelledTappableIcon()
    : super(
        name: 'i18n_7',
        description:
            'An Icon or Image that is the only content of a tap target has '
            'no accessible name without a semanticLabel.',
      );

  static const LintCode code = LintCode(
    'i18n_7',
    'I18N-7: a tappable Icon or Image without a semantic label is banned',
    correctionMessage: 'Set semanticLabel.',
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
    if (!isCreationOf(node, _glyphClasses)) return;
    if (isSetArgument(node.argumentList, semanticLabelArgument)) return;
    if (_isLabelledByAncestor(node)) return;
    rule.reportAtNode(node.constructorName);
  }

  bool _isLabelledByAncestor(InstanceCreationExpression node) {
    AstNode? tappable;
    for (final ancestor in widgetAncestors(node)) {
      if (isCreationOf(ancestor, _labellingClasses)) return true;
      if (_isLabelledIconButton(ancestor)) return true;
      if (tappable == null && isTappableCreation(ancestor, _tappableClasses)) {
        tappable = ancestor;
      }
    }
    if (tappable == null) return true;
    return subtreeHas(tappable, _isText);
  }

  bool _isLabelledIconButton(AstNode ancestor) =>
      isCreationOf(ancestor, {iconButtonClass}) &&
      isSetArgument(
        (ancestor as InstanceCreationExpression).argumentList,
        tooltipArgument,
      );

  bool _isText(AstNode node) => isCreationOf(node, {textClass});
}
