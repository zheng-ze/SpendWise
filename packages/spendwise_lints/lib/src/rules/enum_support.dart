import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:spendwise_lints/src/rules/member_support.dart';
import 'package:spendwise_lints/src/rules/money_support.dart';
import 'package:spendwise_lints/src/rules/receiver_support.dart';
import 'package:spendwise_lints/src/rules/type_support.dart';

const codedEnumRoots = [
  'app/lib/persistence/mappers/',
  'app/lib/settings/',
  'packages/domain/lib/',
];

const _valuesName = 'values';
const _coreEnumOwners = {'Enum', 'EnumName'};

bool isCodedEnumFile(String path) =>
    isCheckedFile(path) && pathInAny(path, codedEnumRoots);

bool isEnumType(DartType? type) {
  final bounded = boundedType(type);
  if (bounded is! InterfaceType) return false;
  return bounded.element is EnumElement || bounded.isDartCoreEnum;
}

bool isSealedType(DartType? type) {
  if (type is! InterfaceType) return false;
  final element = type.element;
  return element is ClassElement && element.isSealed;
}

bool isEnumIterable(DartType? type) =>
    type is InterfaceType &&
    type.typeArguments.length == 1 &&
    isEnumType(type.typeArguments.single);

bool isCoreEnumMember(Element? element) {
  final library = element?.library;
  if (library == null || !library.isDartCore) return false;
  return _coreEnumOwners.contains(element?.enclosingElement?.name);
}

bool isValuesList(Expression? expression) {
  if (expression == null) return false;
  final identifier = switch (unwrapParentheses(expression)) {
    PrefixedIdentifier(:final identifier) => identifier,
    PropertyAccess(:final propertyName) => propertyName,
    DotShorthandPropertyAccess(:final propertyName) => propertyName,
    final SimpleIdentifier identifier => identifier,
    _ => null,
  };
  final element = identifier?.element;
  if (element is! GetterElement || element.name != _valuesName) return false;
  return element.enclosingElement is EnumElement;
}

class EnumMemberVisitor extends SimpleAstVisitor<void> {
  EnumMemberVisitor(this.rule, this.member);

  final AnalysisRule rule;
  final String member;

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (node.name != member || !isCoreEnumMember(node.element)) return;
    rule.reportAtNode(accessOf(node));
  }

  @override
  void visitPatternField(PatternField node) {
    if (node.effectiveName != member) return;
    if (isCoreEnumMember(node.element)) rule.reportAtNode(node);
  }
}
