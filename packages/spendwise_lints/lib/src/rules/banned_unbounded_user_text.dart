import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/error/error.dart';
import 'package:spendwise_lints/src/rules/a11y_support.dart';
import 'package:spendwise_lints/src/rules/money_support.dart';
import 'package:spendwise_lints/src/rules/widget_support.dart';

const _domainLibrary = 'package:domain/';
const _appLibrary = 'package:spendwise/';
const _domainTextFields = {
  'name',
  'title',
  'label',
  'note',
  'memo',
  'description',
  'payee',
};
const _appTextFields = {'name', 'note', 'memo', 'payee'};
const _maxLines = 'maxLines';
const _overflow = 'overflow';

class BannedUnboundedUserText extends AnalysisRule {
  BannedUnboundedUserText()
    : super(
        name: 'i18n_11',
        description:
            'A Text showing a name or note the user typed can be any length '
            'and breaks the layout without maxLines and overflow.',
      );

  static const LintCode code = LintCode(
    'i18n_11',
    'I18N-11: Text showing user-entered data without maxLines or overflow is '
        'banned',
    correctionMessage: 'Set overflow: TextOverflow.ellipsis and maxLines.',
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
    if (createdClassName(node) != textClass) return;
    final arguments = node.argumentList;
    final bounded =
        namedArgumentOf(arguments, _maxLines) != null &&
        namedArgumentOf(arguments, _overflow) != null;
    if (bounded || !_showsUserText(arguments)) return;
    rule.reportAtNode(node.constructorName);
  }

  bool _showsUserText(ArgumentList arguments) {
    final positional = arguments.arguments.where((a) => a is! NamedArgument);
    final finder = _UserFieldFinder();
    positional.firstOrNull?.accept(finder);
    return finder.found;
  }
}

class _UserFieldFinder extends RecursiveAstVisitor<void> {
  bool found = false;

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    final element = node.element;
    if (element is! GetterElement || !element.returnType.isDartCoreString) {
      return;
    }
    final uri = element.library.uri.toString();
    final domainText =
        uri.startsWith(_domainLibrary) && _domainTextFields.contains(node.name);
    final appText =
        uri.startsWith(_appLibrary) && _appTextFields.contains(node.name);
    if (domainText || appText) found = true;
  }
}
