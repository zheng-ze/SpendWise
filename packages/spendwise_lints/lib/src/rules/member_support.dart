import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:spendwise_lints/src/rules/receiver_support.dart';
import 'package:spendwise_lints/src/rules/type_support.dart';

bool isInstanceMember(Element? element) {
  if (element is! MethodElement && element is! GetterElement) return false;
  if ((element! as ExecutableElement).isStatic) return false;
  final owner = element.enclosingElement;
  return owner is InterfaceElement || owner is ExtensionElement;
}

DartType? memberReceiverType(SimpleIdentifier node) {
  final parent = node.parent;
  if (parent is MethodInvocation && parent.methodName == node) {
    final target = parent.realTarget;
    if (target != null) return boundedType(target.staticType);
  }
  if (parent is PrefixedIdentifier && parent.identifier == node) {
    return boundedType(parent.prefix.staticType);
  }
  if (parent is PropertyAccess && parent.propertyName == node) {
    return boundedType(parent.realTarget.staticType);
  }
  return isInstanceMember(node.element) ? implicitThisType(node) : null;
}

AstNode accessOf(SimpleIdentifier node) => switch (node.parent) {
  final MethodInvocation parent when parent.methodName == node => parent,
  final PrefixedIdentifier parent when parent.identifier == node => parent,
  final PropertyAccess parent when parent.propertyName == node => parent,
  _ => node,
};

FunctionBody? outermostBodyOf(AstNode node) {
  FunctionBody? body;
  for (AstNode? current = node; current != null; current = current.parent) {
    if (current is FunctionBody) body = current;
  }
  return body;
}

VariableDeclaration? stableDeclarationOf(Expression expression) {
  if (expression is! SimpleIdentifier) return null;
  final element = expression.element;
  if (element is! LocalVariableElement) return null;
  final body = outermostBodyOf(expression);
  if (!element.isFinal && _isReassigned(body, element)) return null;
  return declarationIn(body, element);
}

Expression resolveLocal(Expression expression) {
  final inner = unwrapParentheses(expression);
  final initializer = stableDeclarationOf(inner)?.initializer;
  return initializer == null ? inner : unwrapParentheses(initializer);
}

bool _isReassigned(AstNode? scope, Element element) {
  final finder = _ReassignmentFinder(element);
  scope?.accept(finder);
  return finder.found;
}

class _ReassignmentFinder extends RecursiveAstVisitor<void> {
  _ReassignmentFinder(this.element);

  final Element element;
  bool found = false;

  @override
  void visitAssignmentExpression(AssignmentExpression node) {
    if (node.writeElement == element) found = true;
    super.visitAssignmentExpression(node);
  }

  @override
  void visitAssignedVariablePattern(AssignedVariablePattern node) {
    if (node.element == element) found = true;
  }
}
