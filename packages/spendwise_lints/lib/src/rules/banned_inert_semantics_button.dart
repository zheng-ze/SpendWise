import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:spendwise_lints/src/banned_rule.dart';
import 'package:spendwise_lints/src/rules/a11y_support.dart';
import 'package:spendwise_lints/src/rules/ast_support.dart';
import 'package:spendwise_lints/src/rules/creation_support.dart';
import 'package:spendwise_lints/src/rules/path_support.dart';

const _button = 'button';
const _excludeSemantics = 'excludeSemantics';
const _enabled = 'enabled';
const _actionArguments = ['onTap', 'onLongPress'];

class BannedInertSemanticsButton extends BannedRule {
  BannedInertSemanticsButton()
    : super(
        'I18N-13',
        banned:
            'excludeSemantics over a button or tap handler with no onTap or '
            'onLongPress on the Semantics',
        alternative: 'pass the tap handler to the Semantics node',
        description:
            'excludeSemantics drops the child actions, so a screen reader '
            'cannot activate the control.',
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
    if (creation.className != semanticsClass) return;
    final arguments = creation.arguments;
    if (_literalOf(arguments, _excludeSemantics) != true) return;
    if (_literalOf(arguments, _enabled) == false) return;
    if (_actionArguments.any((name) => isSetArgument(arguments, name))) return;
    if (!_isButton(arguments) && !subtreeHas(creation.node, hasTapHandler)) {
      return;
    }
    rule.reportAtNode(creation.head);
  }

  bool _isButton(ArgumentList arguments) =>
      isSetArgument(arguments, _button) &&
      _literalOf(arguments, _button) != false;

  bool? _literalOf(ArgumentList arguments, String name) {
    final value = namedArgumentOf(arguments, name);
    return value is BooleanLiteral ? value.value : null;
  }
}
