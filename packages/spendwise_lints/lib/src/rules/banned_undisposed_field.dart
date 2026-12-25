import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:spendwise_lints/src/rules/creation_support.dart';
import 'package:spendwise_lints/src/rules/lifecycle_support.dart';
import 'package:spendwise_lints/src/rules/money_support.dart';
import 'package:spendwise_lints/src/rules/riverpod_support.dart';

const _releaseNames = {'dispose', 'cancel'};
const _cancelName = 'cancel';
const _onDisposeName = 'onDispose';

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

bool _createsValue(Expression? expression) => switch (expression) {
  ParenthesizedExpression() => _createsValue(expression.expression),
  CascadeExpression() => _createsValue(expression.target),
  ConditionalExpression() =>
    _createsValue(expression.thenExpression) ||
        _createsValue(expression.elseExpression),
  BinaryExpression(operator: Token(type: TokenType.QUESTION_QUESTION)) =>
    _createsValue(expression.leftOperand) ||
        _createsValue(expression.rightOperand),
  MethodInvocation() || DotShorthandInvocation() => true,
  _ => creationOf(expression) != null,
};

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

Set<String> _initializedNames(ClassDeclaration node) => {
  for (final member
      in node.body.childEntities.whereType<ConstructorDeclaration>())
    for (final initializer
        in member.initializers.whereType<ConstructorFieldInitializer>())
      if (_createsValue(initializer.expression)) initializer.fieldName.name,
};

Set<String> _releasedNames(ClassDeclaration node) {
  final callbacks = _disposeCallbacks(node);
  final roots = <AstNode>[
    ..._releaseMethods(node),
    for (final callback in callbacks) ..._bodiesOf(node, callback),
  ];
  return {
    for (final call in callsReachableFrom(node, roots, _releaseNames))
      ..._releasedBy(call.realTarget),
    for (final callback in callbacks) ?_tornOffTarget(callback),
  };
}

Iterable<MethodDeclaration> _releaseMethods(ClassDeclaration node) {
  final disposers = methodsNamed(node, disposeName);
  if (disposers.isNotEmpty || isStateClass(node)) return disposers;
  return methodsNamed(node, _cancelName);
}

List<Expression> _disposeCallbacks(ClassDeclaration node) => [
  for (final call in callsReachableFrom(node, [node], {_onDisposeName}))
    if (isRefType(call.realTarget?.staticType))
      for (final argument in call.argumentList.arguments)
        argument.argumentExpression,
];

Iterable<AstNode> _bodiesOf(ClassDeclaration node, Expression callback) =>
    switch (callback) {
      FunctionExpression() => [callback],
      SimpleIdentifier() => methodsNamed(node, callback.name),
      _ => const [],
    };

String? _tornOffTarget(Expression callback) {
  final access = memberAccess(callback);
  if (access == null) return null;
  final (receiver, member) = access;
  return _releaseNames.contains(member.name) ? fieldName(receiver) : null;
}

Iterable<String> _releasedBy(Expression? target) {
  final name = fieldName(target);
  if (target == null || name == null) return const [];
  return _loopedNames(target, name) ?? [name];
}

Iterable<String>? _loopedNames(AstNode node, String variable) {
  for (var parent = node.parent; parent != null; parent = parent.parent) {
    final parts = switch (parent) {
      ForStatement() => parent.forLoopParts,
      ForElement() => parent.forLoopParts,
      _ => null,
    };
    if (parts is! ForEachPartsWithDeclaration) continue;
    if (parts.loopVariable.name.lexeme != variable) continue;
    final iterable = parts.iterable;
    if (iterable is! ListLiteral) return null;
    return iterable.elements.map(_elementName).nonNulls;
  }
  return null;
}

String? _elementName(CollectionElement element) => switch (element) {
  NullAwareElement() => _elementName(element.value),
  Expression() => fieldName(element),
  _ => null,
};

List<VariableDeclaration> _disposableFields(ClassDeclaration node) => [
  for (final member in node.body.childEntities.whereType<FieldDeclaration>())
    for (final variable in member.fields.variables)
      if (isDisposableType(variable.declaredFragment?.element.type)) variable,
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
    final initialized = _initializedNames(node);
    for (final variable in fields) {
      final name = variable.name.lexeme;
      final created =
          _createsValue(variable.initializer) ||
          assignments.created.contains(name) ||
          initialized.contains(name);
      final leaked = created && !released.contains(name);
      if (leaked) rule.reportAtToken(variable.name);
    }
  }
}
