import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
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
    registry.addTopLevelVariableDeclaration(this, visitor);
    registry.addFieldDeclaration(this, visitor);
    registry.addMethodDeclaration(this, visitor);
    registry.addPrefixedIdentifier(this, visitor);
    registry.addPropertyAccess(this, visitor);
  }
}

bool _isImmutable(VariableDeclarationList list) => list.isFinal || list.isConst;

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
      final singleton = variable.name.lexeme == _instanceName;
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
