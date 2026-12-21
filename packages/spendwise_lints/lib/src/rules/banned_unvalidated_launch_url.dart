import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:spendwise_lints/src/rules/money_support.dart';

const _linkSeam = 'app/lib/ui/common/external_link.dart';
const _launchFunctions = {'launchUrl', 'launchUrlString'};
const _validatorName = 'validatedExternalUri';

class BannedUnvalidatedLaunchUrl extends AnalysisRule {
  BannedUnvalidatedLaunchUrl()
    : super(
        name: 'sec_9',
        description:
            'Launching a URL that was not validated lets a crafted link open '
            'a hostile scheme or host from a finance app.',
      );

  static const LintCode code = LintCode(
    'sec_9',
    'SEC-9: launchUrl on unvalidated input is banned',
    correctionMessage:
        'Validate the scheme and host first: pass the result of '
        'validatedExternalUri from app/lib/ui/common/external_link.dart.',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    final path = context.definingUnit.file.path;
    if (!isProductionFile(path) || pathInAny(path, [_linkSeam])) return;
    registry.addMethodInvocation(this, _Visitor(this));
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (!_launchFunctions.contains(node.methodName.name)) return;
    final first = node.argumentList.arguments.firstOrNull;
    if (first is MethodInvocation && first.methodName.name == _validatorName) {
      return;
    }
    rule.reportAtNode(node.methodName);
  }
}
