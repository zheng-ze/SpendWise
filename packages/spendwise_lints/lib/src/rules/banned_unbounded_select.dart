import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:spendwise_lints/src/rules/drift_support.dart';
import 'package:spendwise_lints/src/rules/type_support.dart';

const _loadingSeam = 'app/lib/persistence/store/drift_store_loading.dart';
const _getName = 'get';
const _rawSelectName = 'customSelect';

class BannedUnboundedSelect extends AnalysisRule {
  BannedUnboundedSelect()
    : super(
        name: 'data_3',
        description:
            'A drift get() without a limit reads every row of a table that '
            'grows with the ledger.',
      );

  static const LintCode code = LintCode(
    'data_3',
    'DATA-3: a drift .get() without a limit on a growing table is banned',
    correctionMessage: 'Paginate or limit.',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (!isTypeCheckedFile(context.definingUnit.file.path)) return;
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
  final unwrapped = unwrapParentheses(target);
  return unwrapped is MethodInvocation &&
      unwrapped.methodName.name == _rawSelectName;
}

bool _inSeam(AstNode node) {
  final unit = node.thisOrAncestorOfType<CompilationUnit>();
  final path = unit?.declaredFragment?.source.fullName;
  return path != null && path.endsWith(_loadingSeam);
}
