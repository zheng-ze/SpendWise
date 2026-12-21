import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/error/error.dart';
import 'package:spendwise_lints/src/rules/type_support.dart';

const _dynamicName = 'dynamic';

class BannedDynamic extends AnalysisRule {
  BannedDynamic()
    : super(
        name: 'type_4',
        description:
            'dynamic turns off type checking, so a wrong member access '
            'fails at runtime instead of at analysis time.',
      );

  static const LintCode code = LintCode(
    'type_4',
    'TYPE-4: dynamic is banned outside the JSON mappers and the type '
        'argument of a Flutter route type',
    correctionMessage: 'Use Object? with an is check.',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    final path = context.definingUnit.file.path;
    if (!isTypeCheckedFile(path) || isMapperFile(path)) return;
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
