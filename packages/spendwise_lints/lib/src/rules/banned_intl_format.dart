import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:spendwise_lints/src/rules/a11y_support.dart';
import 'package:spendwise_lints/src/rules/money_support.dart';

const _formatClasses = {'DateFormat', 'NumberFormat'};
const _appRoot = 'app/lib/';
const _seams = ['app/lib/ui/format/'];
const _localeArgument = 'locale';
const _defaultConstructorLocaleIndex = 2;
const _namedConstructorLocaleIndex = 1;

class BannedIntlFormat extends AnalysisRule {
  BannedIntlFormat()
    : super(
        name: 'i18n_5',
        description:
            'A DateFormat or NumberFormat outside the format seam, or without '
            'an explicit locale, formats with whatever locale is ambient.',
      );

  static const LintCode code = LintCode(
    'i18n_5',
    'I18N-5: DateFormat and NumberFormat without an explicit locale, and any '
        'use outside app/lib/ui/format/, are banned',
    correctionMessage: 'Use app/lib/ui/format/ with an explicit locale.',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    final path = context.definingUnit.file.path;
    if (!isProductionFile(path) || !path.contains(_appRoot)) return;
    registry.addInstanceCreationExpression(
      this,
      _Visitor(this, inSeam: pathInAny(path, _seams)),
    );
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule, {required this.inSeam});

  final AnalysisRule rule;
  final bool inSeam;

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    if (!isCreationOf(node, _formatClasses)) return;
    if (inSeam && _hasLocale(node)) return;
    rule.reportAtNode(node.constructorName);
  }

  bool _hasLocale(InstanceCreationExpression node) {
    final arguments = node.argumentList;
    if (isSetArgument(arguments, _localeArgument)) return true;
    final positional = arguments.arguments.where((a) => a is! NamedArgument);
    final isDefault = node.constructorName.name == null;
    final needed = isDefault
        ? _defaultConstructorLocaleIndex
        : _namedConstructorLocaleIndex;
    return positional.length >= needed;
  }
}
