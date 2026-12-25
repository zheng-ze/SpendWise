import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:spendwise_lints/src/banned_rule.dart';
import 'package:spendwise_lints/src/rules/path_support.dart';

const _linkSeam = 'app/lib/ui/common/external_link.dart';
const _launchFunctions = {'launchUrl', 'launchUrlString'};
const _validatorName = 'validatedExternalUri';

class BannedUnvalidatedLaunchUrl extends BannedRule {
  BannedUnvalidatedLaunchUrl()
    : super(
        'SEC-9',
        banned: 'launchUrl on unvalidated input',
        alternative:
            'validate the scheme and host first, with validatedExternalUri '
            'from app/lib/ui/common/external_link.dart',
        description:
            'Launching a URL that was not validated lets a crafted link open '
            'a hostile scheme or host from a finance app.',
      );

  @override
  bool appliesTo(String path) =>
      isProductionFile(path) && !pathInAny(path, [_linkSeam]);

  @override
  void registerVisitors(RuleVisitorRegistry registry, RuleContext context) {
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
