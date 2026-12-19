import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';

/// Enums that are persisted, restored from settings, or declared by the domain.
/// Private enums in `persistence/store/` are never stored, so they need no
/// code.
const codedEnumRoots = [
  'app/lib/persistence/mappers/',
  'app/lib/settings/',
  'packages/domain/lib/',
];

const _valuesName = 'values';

bool isEnumType(DartType? type) {
  if (type is! InterfaceType) return false;
  return type.element is EnumElement || type.isDartCoreEnum;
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

/// True for `Kind.values` and for a bare `values` inside the enum.
bool isValuesList(Expression? expression) {
  final name = switch (expression) {
    PrefixedIdentifier() => expression.identifier.name,
    PropertyAccess() => expression.propertyName.name,
    SimpleIdentifier() => expression.name,
    _ => null,
  };
  return name == _valuesName && isEnumIterable(expression?.staticType);
}

/// Reports `value.member` on an enum, written as `a.member` or `a.b.member`.
class EnumMemberVisitor extends SimpleAstVisitor<void> {
  EnumMemberVisitor(this.rule, this.member);

  final AnalysisRule rule;
  final String member;

  @override
  void visitPrefixedIdentifier(PrefixedIdentifier node) {
    if (node.identifier.name != member) return;
    if (isEnumType(node.prefix.staticType)) rule.reportAtNode(node);
  }

  @override
  void visitPropertyAccess(PropertyAccess node) {
    if (node.propertyName.name != member) return;
    if (isEnumType(node.realTarget.staticType)) rule.reportAtNode(node);
  }
}
