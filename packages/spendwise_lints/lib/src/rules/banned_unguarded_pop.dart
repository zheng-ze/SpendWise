import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:spendwise_lints/src/banned_rule.dart';
import 'package:spendwise_lints/src/rules/lifecycle_support.dart';
import 'package:spendwise_lints/src/rules/mounted_guard_support.dart';

const _routeSeamPush = 'pushAppRoute';
const _navigatorMethods = {'pop', 'maybePop', 'popUntil'};

class BannedUnguardedPop extends BannedRule {
  BannedUnguardedPop()
    : super(
        'NAV-4',
        banned: 'pop after await without a mounted check',
        alternative: 'check mounted first',
        description:
            'Popping or pushing a route after an await throws when the '
            'screen was disposed while the future was pending.',
      );

  @override
  void registerVisitors(RuleVisitorRegistry registry, RuleContext context) {
    registry.addMethodInvocation(this, _Visitor(this));
  }
}

bool _isNavigatorCall(MethodInvocation node) {
  return _navigatorMethods.contains(node.methodName.name) &&
      isNavigatorTarget(node.realTarget);
}

bool _isSeamPush(MethodInvocation node) {
  final element = node.methodName.element;
  return element is TopLevelFunctionElement && element.name == _routeSeamPush;
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (!_isNavigatorCall(node) && !_isSeamPush(node)) return;
    final body = node.thisOrAncestorOfType<FunctionBody>();
    if (body == null) return;
    if (!isUnguardedAfterAwait(node, body)) return;
    rule.reportAtNode(node.methodName);
  }
}
