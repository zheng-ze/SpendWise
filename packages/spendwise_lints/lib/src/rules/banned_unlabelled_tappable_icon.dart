import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:spendwise_lints/src/banned_rule.dart';
import 'package:spendwise_lints/src/rules/a11y_support.dart';
import 'package:spendwise_lints/src/rules/ast_support.dart';
import 'package:spendwise_lints/src/rules/creation_support.dart';
import 'package:spendwise_lints/src/rules/path_support.dart';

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

class BannedUnlabelledTappableIcon extends BannedRule {
  BannedUnlabelledTappableIcon()
    : super(
        'I18N-7',
        banned: 'a tappable Icon or Image without a semantic label',
        alternative: 'set semanticLabel',
        description:
            'An Icon or Image that is the only content of a tap target has '
            'no accessible name without a semanticLabel.',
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
    if (!_glyphClasses.contains(creation.className)) return;
    if (isSetArgument(creation.arguments, semanticLabelArgument)) return;
    if (_isLabelledByAncestor(creation.node)) return;
    rule.reportAtNode(creation.head);
  }

  bool _isLabelledByAncestor(Expression node) {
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
      isSetArgument(creationOf(ancestor)!.arguments, tooltipArgument);

  bool _isText(AstNode node) => isCreationOf(node, {textClass});
}
