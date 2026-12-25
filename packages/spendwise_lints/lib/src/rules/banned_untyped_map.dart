import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:spendwise_lints/src/banned_rule.dart';
import 'package:spendwise_lints/src/rules/path_support.dart';

const _mapName = 'Map';
const _mapArgumentCount = 2;

class BannedUntypedMap extends BannedRule {
  BannedUntypedMap()
    : super(
        'DATA-8',
        banned:
            'Map<String, dynamic> and Map<String, Object?> outside the JSON '
            'mappers',
        alternative: 'use a typed model',
        plural: true,
        description:
            'A string-keyed map of untyped values used as a model hides its '
            'fields from the analyzer and from every reader.',
      );

  @override
  bool appliesTo(String path) => isTypeCheckedFile(path) && !isMapperFile(path);

  @override
  void registerVisitors(RuleVisitorRegistry registry, RuleContext context) {
    final visitor = _Visitor(this);
    registry
      ..addNamedType(this, visitor)
      ..addSetOrMapLiteral(this, visitor);
  }
}

bool _isUntyped(DartType type) => type is DynamicType || type.isDartCoreObject;

bool _isStringKeyedUntypedMap(DartType? type) {
  if (type is! InterfaceType || !type.isDartCoreMap) return false;
  if (type.typeArguments.length != _mapArgumentCount) return false;
  final key = type.typeArguments.first;
  return key.isDartCoreString && _isUntyped(type.typeArguments.last);
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitNamedType(NamedType node) {
    if (node.name.lexeme != _mapName) return;
    if (_isStringKeyedUntypedMap(node.type)) rule.reportAtNode(node);
  }

  @override
  void visitSetOrMapLiteral(SetOrMapLiteral node) {
    if (node.typeArguments == null) return;
    if (_isStringKeyedUntypedMap(node.staticType)) rule.reportAtNode(node);
  }
}
