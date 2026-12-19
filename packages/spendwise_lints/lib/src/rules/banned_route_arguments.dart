import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/error/error.dart';

import 'money_support.dart';
import 'widget_support.dart';

const _routeSettingsName = 'RouteSettings';
const _argumentsName = 'arguments';

class BannedRouteArguments extends AnalysisRule {
  BannedRouteArguments()
    : super(
        name: 'nav_3',
        description:
            'Route arguments are untyped, so a renamed or reshaped argument '
            'fails at run time instead of at compile time.',
      );

  static const LintCode code = LintCode(
    'nav_3',
    'NAV-3: untyped route arguments are banned',
    correctionMessage: 'Use typed fields on the route class.',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (!isProductionFile(context.definingUnit.file.path)) return;
    final visitor = _Visitor(this);
    registry.addPrefixedIdentifier(this, visitor);
    registry.addPropertyAccess(this, visitor);
    registry.addInstanceCreationExpression(this, visitor);
  }
}

bool _isRouteSettings(DartType? type) =>
    hasSupertypeNamed(type, _routeSettingsName);

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitPrefixedIdentifier(PrefixedIdentifier node) {
    if (node.identifier.name != _argumentsName) return;
    if (!_isRouteSettings(node.prefix.staticType)) return;
    rule.reportAtNode(node.identifier);
  }

  @override
  void visitPropertyAccess(PropertyAccess node) {
    if (node.propertyName.name != _argumentsName) return;
    if (!_isRouteSettings(node.realTarget.staticType)) return;
    rule.reportAtNode(node.propertyName);
  }

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    if (createdClassName(node) != _routeSettingsName) return;
    for (final argument in node.argumentList.arguments) {
      if (argument is! NamedArgument) continue;
      if (argument.name.lexeme == _argumentsName) rule.reportAtNode(argument);
    }
  }
}
