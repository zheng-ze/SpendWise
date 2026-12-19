import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

import 'lifecycle_support.dart';
import 'money_support.dart';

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
    final target = node.leftHandSide;
    final name = switch (target) {
      SimpleIdentifier() => target.name,
      PropertyAccess() => target.propertyName.name,
      _ => null,
    };
    if (name != null && _createsValue(node.rightHandSide)) created.add(name);
    super.visitAssignmentExpression(node);
  }
}

Set<String> _releasedNames(ClassDeclaration node) {
  final released = <String>{};
  for (final call in callsInMethod(node, disposeName, _releaseNames)) {
    final target = call.target;
    if (target is SimpleIdentifier) released.add(target.name);
    if (target is PropertyAccess) released.add(target.propertyName.name);
  }
  return released;
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitClassDeclaration(ClassDeclaration node) {
    final assignments = _Assignments();
    node.accept(assignments);
    final released = _releasedNames(node);
    for (final member
        in node.body.childEntities.whereType<FieldDeclaration>()) {
      _checkField(member, assignments.created, released);
    }
  }

  void _checkField(
    FieldDeclaration field,
    Set<String> assigned,
    Set<String> released,
  ) {
    for (final variable in field.fields.variables) {
      final type = variable.declaredFragment?.element.type;
      if (!disposableTypes.contains(typeName(type))) continue;
      final name = variable.name.lexeme;
      final created =
          _createsValue(variable.initializer) || assigned.contains(name);
      final leaked = created && !released.contains(name);
      if (leaked) rule.reportAtToken(variable.name);
    }
  }
}
