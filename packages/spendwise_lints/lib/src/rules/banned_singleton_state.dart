import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/error/error.dart';
import 'package:spendwise_lints/src/rules/money_support.dart';

const _instanceName = 'instance';
const _projectPackage = 'package:spendwise/';

class BannedSingletonState extends AnalysisRule {
  BannedSingletonState()
    : super(
        name: 'river_10',
        description:
            'A singleton or mutable global is hidden shared state that tests '
            'and providers cannot replace or reset.',
      );

  static const LintCode code = LintCode(
    'river_10',
    'RIVER-10: singletons and top-level or static mutable state are banned',
    correctionMessage: 'Use constructor injection.',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (!isProductionFile(context.definingUnit.file.path)) return;
    final visitor = _Visitor(this, context.libraryElement);
    registry
      ..addTopLevelVariableDeclaration(this, visitor)
      ..addFieldDeclaration(this, visitor)
      ..addMethodDeclaration(this, visitor)
      ..addPrefixedIdentifier(this, visitor)
      ..addPropertyAccess(this, visitor);
  }
}

bool _isImmutable(VariableDeclarationList list) => list.isFinal || list.isConst;

bool _isHandedOut(FieldDeclaration node, VariableDeclaration variable) {
  final field = variable.declaredFragment?.element;
  final owner = node.thisOrAncestorOfType<ClassDeclaration>();
  if (field is! FieldElement || owner == null) return false;
  final type = field.type;
  if (type is! InterfaceType) return false;
  if (type.element != field.enclosingElement) return false;
  return owner.body.childEntities
      .map(_accessorBody)
      .nonNulls
      .any((body) => _returns(body, field));
}

FunctionBody? _accessorBody(Object member) => switch (member) {
  ConstructorDeclaration(factoryKeyword: != null) => member.body,
  MethodDeclaration(isStatic: true, isGetter: true) => member.body,
  _ => null,
};

bool _returns(FunctionBody body, FieldElement field) {
  final returns = _Returns(field);
  if (body is ExpressionFunctionBody) returns.check(body.expression);
  body.accept(returns);
  return returns.found;
}

class _Returns extends RecursiveAstVisitor<void> {
  _Returns(this.field);

  final FieldElement field;
  bool found = false;

  void check(Expression? expression) {
    final element = switch (expression?.unParenthesized) {
      final SimpleIdentifier name => name.element,
      PrefixedIdentifier(:final identifier) => identifier.element,
      PropertyAccess(:final propertyName) => propertyName.element,
      _ => null,
    };
    if (element is PropertyAccessorElement && element.variable == field) {
      found = true;
    }
  }

  @override
  void visitFunctionExpression(FunctionExpression node) {}

  @override
  void visitReturnStatement(ReturnStatement node) => check(node.expression);
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule, this.ownLibrary);

  final AnalysisRule rule;
  final LibraryElement? ownLibrary;

  @override
  void visitTopLevelVariableDeclaration(TopLevelVariableDeclaration node) {
    if (_isImmutable(node.variables)) return;
    for (final variable in node.variables.variables) {
      rule.reportAtToken(variable.name);
    }
  }

  @override
  void visitFieldDeclaration(FieldDeclaration node) {
    if (!node.isStatic) return;
    final mutable = !_isImmutable(node.fields);
    for (final variable in node.fields.variables) {
      final singleton =
          variable.name.lexeme == _instanceName || _isHandedOut(node, variable);
      if (mutable || singleton) rule.reportAtToken(variable.name);
    }
  }

  @override
  void visitMethodDeclaration(MethodDeclaration node) {
    final singleton =
        node.isStatic && node.isGetter && node.name.lexeme == _instanceName;
    if (singleton) rule.reportAtToken(node.name);
  }

  @override
  void visitPrefixedIdentifier(PrefixedIdentifier node) =>
      _checkInstance(node.identifier);

  @override
  void visitPropertyAccess(PropertyAccess node) =>
      _checkInstance(node.propertyName);

  void _checkInstance(SimpleIdentifier identifier) {
    if (identifier.name != _instanceName) return;
    final element = identifier.element;
    if (element is! ExecutableElement || !element.isStatic) return;
    if (_isProjectLibrary(element.library)) rule.reportAtNode(identifier);
  }

  bool _isProjectLibrary(LibraryElement? library) {
    if (library == null) return false;
    if (library.uri == ownLibrary?.uri) return true;
    return library.uri.toString().startsWith(_projectPackage);
  }
}
