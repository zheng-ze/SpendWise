import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

import 'money_support.dart';
import 'mounted_guard_support.dart';
import 'widget_support.dart';

const _navigatorStateName = 'NavigatorState';
const _navigatorName = 'Navigator';
const _routeSeamPush = 'pushAppRoute';
const _navigatorMethods = {'pop', 'maybePop', 'popUntil'};

class BannedUnguardedPop extends AnalysisRule {
  BannedUnguardedPop()
    : super(
        name: 'nav_4',
        description:
            'Popping or pushing a route after an await throws when the '
            'screen was disposed while the future was pending.',
      );

  static const LintCode code = LintCode(
    'nav_4',
    'NAV-4: pop after await without a mounted check is banned',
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

bool _isNavigatorCall(MethodInvocation node) {
  if (!_navigatorMethods.contains(node.methodName.name)) return false;
  final target = node.realTarget;
  if (target == null) return false;
  if (hasSupertypeNamed(target.staticType, _navigatorStateName)) return true;
  return target is SimpleIdentifier && target.name == _navigatorName;
}

bool _isSeamPush(MethodInvocation node) =>
    node.target == null && node.methodName.name == _routeSeamPush;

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
