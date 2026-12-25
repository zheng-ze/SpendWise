import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:spendwise_lints/src/banned_rule.dart';
import 'package:spendwise_lints/src/rules/path_support.dart';
import 'package:spendwise_lints/src/rules/type_support.dart';

const _dynamicName = 'dynamic';

class BannedDynamic extends BannedRule {
  BannedDynamic()
    : super(
        'TYPE-4',
        banned:
            'dynamic outside the JSON mappers, except as the type argument of '
            'a Flutter route type',
        alternative: 'use Object? with an is check',
        description:
            'dynamic turns off type checking, so a wrong member access '
            'fails at runtime instead of at analysis time.',
      );

  @override
  bool appliesTo(String path) => isTypeCheckedFile(path) && !isMapperFile(path);

  @override
  void registerVisitors(RuleVisitorRegistry registry, RuleContext context) {
    registry.addNamedType(this, _Visitor(this));
  }
}

bool _isRouteTypeArgument(NamedType node) {
  final arguments = node.parent;
  if (arguments is! TypeArgumentList) return false;
  final owner = arguments.parent;
  return owner is NamedType && isFlutterRouteType(owner.type);
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitNamedType(NamedType node) {
    final isDynamic =
        node.name.lexeme == _dynamicName && node.type is DynamicType;
    if (isDynamic && !_isRouteTypeArgument(node)) rule.reportAtNode(node);
  }
}
