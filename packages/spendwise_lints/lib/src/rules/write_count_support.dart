import 'dart:math';

import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:spendwise_lints/src/rules/drift_support.dart';

const _loopFactor = 2;

typedef WriteHelpers = Set<Element>;

bool isWriteCall(MethodInvocation node, WriteHelpers helpers) {
  final element = node.methodName.element?.baseElement;
  return isDriftWrite(node) || (element != null && helpers.contains(element));
}

bool _exits(Statement statement) {
  if (statement is ReturnStatement) return true;
  if (statement is Block) {
    return statement.statements.isNotEmpty && _exits(statement.statements.last);
  }
  if (statement is! ExpressionStatement) return false;
  return statement.expression is ThrowExpression;
}

class WriteCounter {
  WriteCounter(this.helpers);

  final WriteHelpers helpers;

  int count(AstNode? node) => switch (node) {
    null => 0,
    FunctionExpression() || FunctionDeclarationStatement() => 0,
    MethodInvocation() => _call(node),
    Block() => _list(node.statements, 0),
    IfStatement() => _branch(node.expression, [
      node.thenStatement,
      node.elseStatement,
    ]),
    IfElement() => _branch(node.expression, [
      node.thenElement,
      node.elseElement,
    ]),
    ConditionalExpression() => _branch(node.condition, [
      node.thenExpression,
      node.elseExpression,
    ]),
    SwitchStatement() => _switch(node.expression, node.members),
    SwitchExpression() => _branch(node.expression, [
      for (final switchCase in node.cases) switchCase.expression,
    ]),
    ForStatement() => _loop(node.forLoopParts, node.body),
    ForElement() => _loop(node.forLoopParts, node.body),
    WhileStatement() => _loop(node.condition, node.body),
    DoStatement() => _loop(node.condition, node.body),
    _ => _sum(node),
  };

  int _switch(Expression expression, List<SwitchMember> members) {
    final counts = [for (final member in members) _list(member.statements, 0)];
    return count(expression) + counts.fold(0, max);
  }

  int _sum(AstNode node) => node.childEntities
      .whereType<AstNode>()
      .map(count)
      .fold(0, (a, b) => a + b);

  int _call(MethodInvocation node) {
    if (isDriftTransaction(node)) return count(node.target);
    final own = isWriteCall(node, helpers) ? 1 : 0;
    return own + _sum(node);
  }

  int _branch(AstNode condition, List<AstNode?> branches) {
    final counts = branches.map(count);
    return count(condition) + counts.fold(0, max);
  }

  int _loop(AstNode header, AstNode body) =>
      count(header) + count(body) * _loopFactor;

  int _list(List<Statement> statements, int index) {
    if (index >= statements.length) return 0;
    final statement = statements[index];
    final next = _list(statements, index + 1);
    if (statement is IfStatement && _exitsEarly(statement)) {
      final then = count(statement.thenStatement);
      return count(statement.expression) + max(then, next);
    }
    return count(statement) + next;
  }

  bool _exitsEarly(IfStatement statement) =>
      statement.elseStatement == null && _exits(statement.thenStatement);
}

class WriteFinder extends RecursiveAstVisitor<void> {
  WriteFinder(this.helpers, {required this.shallow});

  final WriteHelpers helpers;
  final bool shallow;
  MethodInvocation? found;

  @override
  void visitFunctionExpression(FunctionExpression node) {
    if (!shallow) super.visitFunctionExpression(node);
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (found != null) return;
    if (isWriteCall(node, helpers)) {
      found = node;
      return;
    }
    if (shallow && isDriftTransaction(node)) return;
    super.visitMethodInvocation(node);
  }
}
