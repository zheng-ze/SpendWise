import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:spendwise_lints/src/banned_rule.dart';
import 'package:spendwise_lints/src/rules/creation_support.dart';
import 'package:spendwise_lints/src/rules/lifecycle_support.dart';

const _routeSettings = 'RouteSettings';

const _namedMethods = {
  'pushNamed',
  'popAndPushNamed',
  'pushReplacementNamed',
  'pushNamedAndRemoveUntil',
  'restorablePushNamed',
  'restorablePopAndPushNamed',
  'restorablePushReplacementNamed',
  'restorablePushNamedAndRemoveUntil',
};

const _routingHosts = {
  'Navigator',
  'MaterialApp',
  'CupertinoApp',
  'WidgetsApp',
};

const _namedRoutingArguments = {
  'routes',
  'onGenerateRoute',
  'onUnknownRoute',
  'initialRoute',
};

class BannedNamedRoute extends BannedRule {
  BannedNamedRoute()
    : super(
        'NAV-2',
        banned: 'named routes and string route names',
        alternative: 'use a typed route class',
        plural: true,
        description:
            'A route found by a string name is not checked by the compiler, '
            'so a renamed route fails at run time.',
      );

  @override
  void registerVisitors(RuleVisitorRegistry registry, RuleContext context) {
    final visitor = _Visitor(this)..register(registry, this);
    registry.addMethodInvocation(this, visitor);
  }
}

class _Visitor extends CreationVisitor {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (!_namedMethods.contains(node.methodName.name)) return;
    if (isNavigatorTarget(node.realTarget)) rule.reportAtNode(node.methodName);
  }

  @override
  void visitCreation(Creation creation) {
    final name = creation.className;
    if (name == _routeSettings) {
      rule.reportAtNode(creation.head);
      return;
    }
    if (!_routingHosts.contains(name)) return;
    for (final argument in creation.arguments.arguments) {
      if (argument is! NamedArgument) continue;
      if (_namedRoutingArguments.contains(argument.name.lexeme)) {
        rule.reportAtNode(argument);
      }
    }
  }
}
