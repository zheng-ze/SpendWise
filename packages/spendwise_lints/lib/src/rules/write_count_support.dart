import 'dart:math';

import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:spendwise_lints/src/rules/creation_support.dart';
import 'package:spendwise_lints/src/rules/drift_support.dart';
import 'package:spendwise_lints/src/rules/receiver_support.dart';
import 'package:spendwise_lints/src/rules/type_support.dart';

const _loopFactor = 2;
const _perElementNames = {
  'map',
  'forEach',
  'expand',
  'fold',
  'reduce',
  'where',
  'any',
  'every',
  'asyncMap',
  'asyncExpand',
};
const _futureLoopNames = {'forEach', 'doWhile'};
const _futureName = 'Future';
const _generatorClasses = {'List', 'Iterable'};
const _generatorName = 'generate';

typedef WriteHelpers = Set<Element>;

bool isWriteCall(MethodInvocation node, WriteHelpers helpers) {
  final element = node.methodName.element?.baseElement;
  return isDriftWrite(node) || (element != null && helpers.contains(element));
}

bool _iterates(DartType? type) =>
    type is InterfaceType &&
    (isIterableType(type) || type.isDartCoreMap || type.isDartAsyncStream);

bool _isFutureClass(Expression? target) =>
    target is SimpleIdentifier &&
    target.element is ClassElement &&
    target.name == _futureName;

bool _repeatsCallbacks(MethodInvocation node) {
  final name = node.methodName.name;
  final target = node.realTarget;
  if (_isFutureClass(target)) return _futureLoopNames.contains(name);
  return _perElementNames.contains(name) &&
      _iterates(receiverTypeOf(node, target));
}

ArgumentList? _generatorArguments(AstNode node) {
  final creation = creationOf(node);
  if (creation == null || creation.name != _generatorName) return null;
  final generates = _generatorClasses.contains(creation.className);
  return generates ? creation.arguments : null;
}

Iterable<Expression> repeatedArguments(AstNode node) {
  final list = switch (node) {
    MethodInvocation() when _repeatsCallbacks(node) => node.argumentList,
    _ => _generatorArguments(node),
  };
  if (list == null) return const [];
  return list.arguments.map(
    (argument) => unwrapParentheses(argument.argumentExpression),
  );
}

bool _isWritingMember(
  Expression target,
  SimpleIdentifier member,
  WriteHelpers helpers,
) =>
    helpers.contains(member.element?.baseElement) ||
    isDriftWriteMember(target.staticType, member);

bool isWriteTearOff(Expression node, WriteHelpers helpers) => switch (node) {
  SimpleIdentifier() => helpers.contains(node.element?.baseElement),
  PrefixedIdentifier() => _isWritingMember(
    node.prefix,
    node.identifier,
    helpers,
  ),
  PropertyAccess() => _isWritingMember(
    node.realTarget,
    node.propertyName,
    helpers,
  ),
  _ => false,
};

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
    InstanceCreationExpression() ||
    DotShorthandConstructorInvocation() => _sum(node) + _repeated(node),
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
    return own + _sum(node) + _repeated(node);
  }

  int _repeated(AstNode node) =>
      repeatedArguments(node).map(_perElement).fold(0, (a, b) => a + b);

  int _perElement(Expression callback) {
    final each = switch (callback) {
      FunctionExpression() => count(callback.body),
      _ => isWriteTearOff(callback, helpers) ? 1 : 0,
    };
    return each * _loopFactor;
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
  AstNode? found;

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
    _visitRepeated(node);
  }

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    super.visitInstanceCreationExpression(node);
    _visitRepeated(node);
  }

  @override
  void visitDotShorthandConstructorInvocation(
    DotShorthandConstructorInvocation node,
  ) {
    super.visitDotShorthandConstructorInvocation(node);
    _visitRepeated(node);
  }

  void _visitRepeated(AstNode node) {
    repeatedArguments(node).forEach(_visitCallback);
  }

  void _visitCallback(Expression callback) {
    if (callback is FunctionExpression) {
      callback.body.accept(this);
    } else if (found == null && isWriteTearOff(callback, helpers)) {
      found = callback;
    }
  }
}
