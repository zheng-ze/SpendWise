import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:spendwise_lints/src/banned_rule.dart';
import 'package:spendwise_lints/src/rules/path_support.dart';

const _codeField = 'code';
const _decoder = 'fromCode';

class EnumRequiresCode extends BannedRule {
  EnumRequiresCode()
    : super(
        'ENUM-5',
        banned:
            'enum in persistence mappers, settings and domain without an int '
            'or String code and a static fromCode returning it',
        alternative: 'add code and fromCode',
        description:
            'A persisted, settings or domain enum needs an explicit code and '
            'a fromCode decoder.',
      );

  @override
  bool appliesTo(String path) => isCodedEnumFile(path);

  @override
  void registerVisitors(RuleVisitorRegistry registry, RuleContext context) {
    registry.addEnumDeclaration(this, _Visitor(this));
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitEnumDeclaration(EnumDeclaration node) {
    if (_hasCode(node) && _hasDecoder(node)) return;
    rule.reportAtToken(node.namePart.typeName);
  }

  bool _hasCode(EnumDeclaration node) {
    final element = node.declaredFragment?.element;
    final getter = element?.thisType.lookUpGetter(_codeField, element.library);
    if (getter == null || getter.isStatic) return false;
    return _isCodeType(getter.returnType);
  }

  bool _hasDecoder(EnumDeclaration node) {
    final enumName = node.namePart.typeName.lexeme;
    return node.body.members.whereType<MethodDeclaration>().any(
      (method) =>
          method.isStatic &&
          method.name.lexeme == _decoder &&
          _returnsEnum(method.returnType?.type, enumName),
    );
  }
}

bool _isCodeType(DartType? type) =>
    type != null && (type.isDartCoreInt || type.isDartCoreString);

bool _returnsEnum(DartType? type, String enumName) =>
    type is InterfaceType && type.element.name == enumName;
