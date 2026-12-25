import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/error/error.dart';
import 'package:spendwise_lints/src/rules/type_support.dart';

const _mapName = 'Map';
const _mapArgumentCount = 2;

class BannedUntypedMap extends AnalysisRule {
  BannedUntypedMap()
    : super(
        name: 'data_8',
        description:
            'A string-keyed map of untyped values used as a model hides its '
            'fields from the analyzer and from every reader.',
      );

  static const LintCode code = LintCode(
    'data_8',
    'DATA-8: a Map<String, dynamic> or Map<String, Object?> model is banned '
        'outside the JSON mappers',
    correctionMessage: 'Use a typed model.',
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
