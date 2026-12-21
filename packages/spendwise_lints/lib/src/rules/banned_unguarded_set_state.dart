import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:spendwise_lints/src/rules/lifecycle_support.dart';
import 'package:spendwise_lints/src/rules/money_support.dart';
import 'package:spendwise_lints/src/rules/mounted_guard_support.dart';

class BannedUnguardedSetState extends AnalysisRule {
  BannedUnguardedSetState()
    : super(
        name: 'life_3',
        description:
            'setState after an await throws when the State unmounted while '
            'the future was pending.',
      );

  static const LintCode code = LintCode(
    'life_3',
    'LIFE-3: setState after await without a mounted check is banned',
    correctionMessage: 'Check mounted first.',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (!isProductionFile(context.definingUnit.file.path)) return;
    registry.addMethodInvocation(this, _Visitor(this));
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (!isImplicitSetState(node)) return;
    final body = node.thisOrAncestorOfType<FunctionBody>();
    if (body == null) return;
    final cls = node.thisOrAncestorOfType<ClassDeclaration>();
    if (cls == null || !isStateClass(cls)) return;
    if (!isUnguardedAfterAwait(node, body)) return;
    rule.reportAtNode(node.methodName);
  }
}
