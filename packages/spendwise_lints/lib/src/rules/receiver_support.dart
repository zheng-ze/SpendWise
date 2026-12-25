import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';

DartType? receiverTypeOf(AstNode node, Expression? target) =>
    target == null ? implicitThisType(node) : boundedType(target.staticType);

DartType? implicitThisType(AstNode node) {
  final declaration = node.thisOrAncestorMatching(_declaresThis);
  final element = switch (declaration) {
    ClassDeclaration() => declaration.declaredFragment?.element,
    MixinDeclaration() => declaration.declaredFragment?.element,
    EnumDeclaration() => declaration.declaredFragment?.element,
    ExtensionTypeDeclaration() => declaration.declaredFragment?.element,
    ExtensionDeclaration() => declaration.declaredFragment?.element,
    _ => null,
  };
  return switch (element) {
    ExtensionElement() => boundedType(element.extendedType),
    InterfaceElement() => element.thisType,
    _ => null,
  };
}

bool _declaresThis(AstNode node) =>
    node is ClassDeclaration ||
    node is MixinDeclaration ||
    node is EnumDeclaration ||
    node is ExtensionTypeDeclaration ||
    node is ExtensionDeclaration;

DartType? boundedType(DartType? type) {
  var current = type;
  final seen = <DartType>{};
  while (current is TypeParameterType && seen.add(current)) {
    current = current.bound;
  }
  return current;
}
