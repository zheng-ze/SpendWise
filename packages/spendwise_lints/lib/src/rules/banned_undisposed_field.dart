import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:spendwise_lints/src/rules/lifecycle_support.dart';
import 'package:spendwise_lints/src/rules/money_support.dart';

const _releaseNames = {'dispose', 'cancel'};

class BannedUndisposedField extends AnalysisRule {
  BannedUndisposedField()
    : super(
        name: 'life_2',
        description:
            'A controller, focus node, timer or subscription the class creates '
            'leaks unless the class releases it in dispose.',
      );

  static const LintCode code = LintCode(
    'life_2',
    'LIFE-2: a controller, focus node, animation controller, timer or '
        'subscription field with no dispose() or cancel() is banned',
    correctionMessage: 'Dispose it in State.dispose.',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (!isProductionFile(context.definingUnit.file.path)) return;
    registry.addClassDeclaration(this, _Visitor(this));
  }
}

bool _createsValue(Expression? expression) =>
    expression is InstanceCreationExpression || expression is MethodInvocation;

class _Assignments extends RecursiveAstVisitor<void> {
  final created = <String>{};

  @override
  void visitConstructorDeclaration(ConstructorDeclaration node) {}

  @override
  void visitAssignmentExpression(AssignmentExpression node) {
    final name = fieldName(node.leftHandSide);
    if (name != null && _createsValue(node.rightHandSide)) created.add(name);
    super.visitAssignmentExpression(node);
  }
}

Set<String> _releasedNames(ClassDeclaration node) => {
  for (final call in callsInMethod(node, disposeName, _releaseNames))
    ?fieldName(call.target),
};

List<VariableDeclaration> _disposableFields(ClassDeclaration node) => [
  for (final member in node.body.childEntities.whereType<FieldDeclaration>())
    for (final variable in member.fields.variables)
      if (disposableTypes.contains(
        typeName(variable.declaredFragment?.element.type),
      ))
        variable,
];

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitClassDeclaration(ClassDeclaration node) {
    final fields = _disposableFields(node);
    if (fields.isEmpty) return;
    final assignments = _Assignments();
    node.accept(assignments);
    final released = _releasedNames(node);
    for (final variable in fields) {
      final name = variable.name.lexeme;
      final created =
          _createsValue(variable.initializer) ||
          assignments.created.contains(name);
      final leaked = created && !released.contains(name);
      if (leaked) rule.reportAtToken(variable.name);
    }
  }
}
