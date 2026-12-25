import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:spendwise_lints/src/rules/creation_support.dart';
import 'package:spendwise_lints/src/rules/member_support.dart';
import 'package:spendwise_lints/src/rules/type_support.dart';

const _sortName = 'sort';
const _copyingMethods = {'toList', 'sublist'};

class BannedForeignSort extends AnalysisRule {
  BannedForeignSort()
    : super(
        name: 'type_8',
        description:
            'List.sort reorders the list in place, so sorting a list the '
            'function received or stores changes it for every other holder.',
      );

  static const LintCode code = LintCode(
    'type_8',
    'TYPE-8: .sort on a list the function does not own is banned',
    correctionMessage: 'Sort a copy.',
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

bool _isFreshList(Expression expression) {
  final inner = unwrapParentheses(expression);
  return switch (inner) {
    ListLiteral() => true,
    CascadeExpression(:final target) => _isFreshList(target),
    ConditionalExpression(:final thenExpression, :final elseExpression) =>
      _isFreshList(thenExpression) && _isFreshList(elseExpression),
    MethodInvocation(:final methodName) => _copyingMethods.contains(
      methodName.name,
    ),
    _ => creationOf(inner) != null && isListType(inner.staticType),
  };
}

bool _isOwned(Expression target) {
  if (_isFreshList(target)) return true;
  final local = unwrapParentheses(target);
  final initializer = stableDeclarationOf(local)?.initializer;
  return initializer != null && _isFreshList(initializer);
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (node.methodName.name != _sortName) return;
    final target = node.realTarget;
    if (target == null || !isListType(target.staticType)) return;
    if (!_isOwned(target)) rule.reportAtNode(node.methodName);
  }
}
