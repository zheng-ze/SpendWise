import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:spendwise_lints/src/banned_rule.dart';
import 'package:spendwise_lints/src/rules/creation_support.dart';
import 'package:spendwise_lints/src/rules/member_support.dart';
import 'package:spendwise_lints/src/rules/path_support.dart';
import 'package:spendwise_lints/src/rules/type_support.dart';

const _sortName = 'sort';
const _copyingMethods = {'toList', 'sublist'};

class BannedForeignSort extends BannedRule {
  BannedForeignSort()
    : super(
        'TYPE-8',
        banned: '.sort on a list the function does not own',
        alternative: 'sort a copy',
        description:
            'List.sort reorders the list in place, so sorting a list the '
            'function received or stores changes it for every other holder.',
      );

  @override
  bool appliesTo(String path) => isTypeCheckedFile(path);

  @override
  void registerVisitors(RuleVisitorRegistry registry, RuleContext context) {
    registry.addMethodInvocation(this, _Visitor(this));
  }
}

bool _isFreshList(Expression expression) {
  final inner = expression.unParenthesized;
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
  final local = target.unParenthesized;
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
