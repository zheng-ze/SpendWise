import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/error/error.dart';

import 'enum_support.dart';
import 'money_support.dart';

const _codeField = 'code';
const _decoder = 'fromCode';

class EnumRequiresCode extends AnalysisRule {
  EnumRequiresCode()
    : super(
        name: 'enum_5',
        description:
            'A persisted, settings or domain enum needs an explicit code and '
            'a fromCode decoder.',
      );

  static const LintCode code = LintCode(
    'enum_5',
    'ENUM-5: an enum without an explicit int or String code and a static '
        'fromCode is banned in persistence, settings and domain',
    correctionMessage: 'Add code and fromCode.',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    final path = context.definingUnit.file.path;
    if (!isCheckedFile(path) || !pathInAny(path, codedEnumRoots)) return;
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

  bool _hasCode(EnumDeclaration node) => node.body.members
      .whereType<FieldDeclaration>()
      .where((field) => !field.isStatic)
      .expand((field) => field.fields.variables)
      .map((variable) => variable.declaredFragment?.element)
      .any(
        (element) => element?.name == _codeField && _isCodeType(element?.type),
      );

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
