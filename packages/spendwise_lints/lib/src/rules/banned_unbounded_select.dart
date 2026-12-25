import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:spendwise_lints/src/banned_rule.dart';
import 'package:spendwise_lints/src/rules/drift_support.dart';
import 'package:spendwise_lints/src/rules/path_support.dart';

const _loadingSeam = 'app/lib/persistence/store/drift_store_loading.dart';
const _getName = 'get';
const _rawSelectName = 'customSelect';

class BannedUnboundedSelect extends BannedRule {
  BannedUnboundedSelect()
    : super(
        'DATA-3',
        banned: 'a drift .get() without a limit',
        alternative: 'paginate or limit',
        description:
            'A drift get() without a limit reads every row of a table that '
            'grows with the ledger.',
      );

  @override
  bool appliesTo(String path) => isTypeCheckedFile(path);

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
    if (node.methodName.name != _getName) return;
    final target = node.realTarget;
    if (target == null || !isDriftSelectable(target.staticType)) return;
    if (_isRawSelect(target) || _inSeam(node)) return;
    if (!hasLimit(target)) rule.reportAtNode(node);
  }
}

bool _isRawSelect(Expression target) {
  final unwrapped = target.unParenthesized;
  return unwrapped is MethodInvocation &&
      unwrapped.methodName.name == _rawSelectName;
}

bool _inSeam(AstNode node) {
  final unit = node.thisOrAncestorOfType<CompilationUnit>();
  final path = unit?.declaredFragment?.source.fullName;
  return path != null && path.endsWith(_loadingSeam);
}
