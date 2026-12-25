import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:spendwise_lints/src/banned_rule.dart';
import 'package:spendwise_lints/src/rules/ast_support.dart';
import 'package:spendwise_lints/src/rules/creation_support.dart';
import 'package:spendwise_lints/src/rules/path_support.dart';

const _formatClasses = {'DateFormat', 'NumberFormat'};
const _appRoot = 'app/lib/';
const _seams = ['app/lib/ui/format/'];
const _localeArgument = 'locale';
const _defaultConstructorLocaleIndex = 2;
const _namedConstructorLocaleIndex = 1;

class BannedIntlFormat extends BannedRule {
  BannedIntlFormat()
    : super(
        'I18N-5',
        banned:
            'DateFormat and NumberFormat without an explicit locale, and any '
            'use outside app/lib/ui/format/',
        alternative: 'use app/lib/ui/format/ with an explicit locale',
        plural: true,
        description:
            'A DateFormat or NumberFormat outside the format seam, or without '
            'an explicit locale, formats with whatever locale is ambient.',
      );

  @override
  bool appliesTo(String path) =>
      isProductionFile(path) && path.contains(_appRoot);

  @override
  void registerVisitors(RuleVisitorRegistry registry, RuleContext context) {
    final path = context.definingUnit.file.path;
    _Visitor(this, inSeam: pathInAny(path, _seams)).register(registry, this);
  }
}

class _Visitor extends CreationVisitor {
  _Visitor(this.rule, {required this.inSeam});

  final AnalysisRule rule;
  final bool inSeam;

  @override
  void visitCreation(Creation creation) {
    if (!_formatClasses.contains(creation.className)) return;
    if (inSeam && _hasLocale(creation)) return;
    rule.reportAtNode(creation.head);
  }

  bool _hasLocale(Creation creation) {
    final arguments = creation.arguments;
    if (isSetArgument(arguments, _localeArgument)) return true;
    final positional = arguments.arguments.where((a) => a is! NamedArgument);
    final needed = creation.name == null
        ? _defaultConstructorLocaleIndex
        : _namedConstructorLocaleIndex;
    return positional.length >= needed;
  }
}
