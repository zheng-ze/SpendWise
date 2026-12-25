import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:spendwise_lints/src/rules/lifecycle_support.dart';

bool isUnguardedAfterAwait(AstNode node, FunctionBody body) {
  final flow = _Flow(node);
  _runningBody(body).accept(flow);
  return flow.reachedUnguarded;
}

FunctionBody _runningBody(FunctionBody body) {
  var current = body;
  while (true) {
    final function = current.parent;
    if (function is! FunctionExpression) return current;
    if (!runsSynchronously(function)) return current;
    final outer = function.thisOrAncestorOfType<FunctionBody>();
    if (outer == null) return current;
    current = outer;
  }
}

class _Awaits extends RecursiveAstVisitor<void> {
  bool found = false;

  @override
  void visitFunctionExpression(FunctionExpression node) {}

  @override
  void visitAwaitExpression(AwaitExpression node) => found = true;

  @override
  void visitForStatement(ForStatement node) {
    if (node.awaitKeyword != null) found = true;
    super.visitForStatement(node);
  }
}

bool _awaits(AstNode node) {
  final awaits = _Awaits();
  node.accept(awaits);
  return awaits.found;
}

bool _coversEveryValue(SwitchStatement node) {
  if (node.members.any(_matchesAnything)) return true;
  final type = node.expression.staticType;
  if (type is! InterfaceType) return false;
  if (type.isDartCoreBool) return true;
  final element = type.element;
  return element is EnumElement ||
      (element is ClassElement && element.isSealed);
}

bool _matchesAnything(SwitchMember member) {
  if (member is SwitchDefault) return true;
  if (member is! SwitchPatternCase) return false;
  final guarded = member.guardedPattern;
  return guarded.pattern is WildcardPattern && guarded.whenClause == null;
}

class _Flow extends RecursiveAstVisitor<void> {
  _Flow(this.target);

  final AstNode target;
  bool reachedUnguarded = false;
  bool _unsafe = false;
  bool _breaks = false;
  bool _continues = false;
  bool _labelled = false;

  (bool, bool) _condition(Expression expression) {
    switch (expression) {
      case ParenthesizedExpression():
        return _condition(expression.expression);
      case PrefixExpression(operator: Token(type: TokenType.BANG)):
        final (whenTrue, whenFalse) = _condition(expression.operand);
        return (whenFalse, whenTrue);
      case BinaryExpression(
        operator: Token(type: TokenType.AMPERSAND_AMPERSAND),
      ):
        return _conjunction(expression);
      case BinaryExpression(operator: Token(type: TokenType.BAR_BAR)):
        return _disjunction(expression);
      case BooleanLiteral():
        return expression.value ? (_unsafe, false) : (false, _unsafe);
      default:
        expression.accept(this);
        final whenTrue = !isMountedCheck(expression) && _unsafe;
        return (whenTrue, _unsafe);
    }
  }

  (bool, bool) _conjunction(BinaryExpression expression) {
    final (leftTrue, leftFalse) = _condition(expression.leftOperand);
    _unsafe = leftTrue;
    final (rightTrue, rightFalse) = _condition(expression.rightOperand);
    return (rightTrue, leftFalse || rightFalse);
  }

  (bool, bool) _disjunction(BinaryExpression expression) {
    final (leftTrue, leftFalse) = _condition(expression.leftOperand);
    _unsafe = leftFalse;
    final (rightTrue, rightFalse) = _condition(expression.rightOperand);
    return (leftTrue || rightTrue, rightFalse);
  }

  (bool, bool) _guarded(Expression expression, CaseClause? clause) {
    if (clause == null) return _condition(expression);
    expression.accept(this);
    final unmatched = _unsafe;
    final guard = clause.guardedPattern.whenClause;
    if (guard == null) return (unmatched, unmatched);
    final (whenTrue, whenFalse) = _condition(guard.expression);
    return (whenTrue, unmatched || whenFalse);
  }

  void _fork((bool, bool) states, AstNode then, AstNode? otherwise) {
    final (whenTrue, whenFalse) = states;
    _unsafe = whenTrue;
    then.accept(this);
    final afterThen = _unsafe;
    _unsafe = whenFalse;
    otherwise?.accept(this);
    _unsafe = _unsafe || afterThen;
  }

  void _loop((bool, bool) Function(bool head) iterate) {
    final head = _unsafe;
    var (next, exit) = iterate(head);
    if (next && !head) (next, exit) = iterate(true);
    _unsafe = exit;
  }

  (bool, bool) _iteration(Statement body) {
    final outerBreaks = _breaks;
    final outerContinues = _continues;
    _breaks = false;
    _continues = false;
    body.accept(this);
    final result = (_unsafe || _continues, _breaks || _labelled);
    _breaks = outerBreaks;
    _continues = outerContinues;
    return result;
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    super.visitMethodInvocation(node);
    if (node == target && _unsafe) reachedUnguarded = true;
  }

  @override
  void visitFunctionExpression(FunctionExpression node) {
    if (!runsSynchronously(node)) return;
    final before = _unsafe;
    node.body.accept(this);
    _unsafe = before;
  }

  @override
  void visitFunctionDeclarationStatement(FunctionDeclarationStatement node) {}

  @override
  void visitAwaitExpression(AwaitExpression node) {
    super.visitAwaitExpression(node);
    _unsafe = true;
  }

  @override
  void visitReturnStatement(ReturnStatement node) {
    super.visitReturnStatement(node);
    _unsafe = false;
  }

  @override
  void visitThrowExpression(ThrowExpression node) {
    super.visitThrowExpression(node);
    _unsafe = false;
  }

  @override
  void visitRethrowExpression(RethrowExpression node) => _unsafe = false;

  @override
  void visitBreakStatement(BreakStatement node) {
    _breaks = _breaks || _unsafe;
    if (node.label != null) _labelled = _labelled || _unsafe;
    _unsafe = false;
  }

  @override
  void visitContinueStatement(ContinueStatement node) {
    _continues = _continues || _unsafe;
    if (node.label != null) _labelled = _labelled || _unsafe;
    _unsafe = false;
  }

  @override
  void visitBinaryExpression(BinaryExpression node) {
    final operator = node.operator.type;
    if (operator == TokenType.QUESTION_QUESTION) {
      node.leftOperand.accept(this);
      final skipped = _unsafe;
      node.rightOperand.accept(this);
      _unsafe = _unsafe || skipped;
      return;
    }
    final shortCircuits =
        operator == TokenType.AMPERSAND_AMPERSAND ||
        operator == TokenType.BAR_BAR;
    if (!shortCircuits) return super.visitBinaryExpression(node);
    final (whenTrue, whenFalse) = _condition(node);
    _unsafe = whenTrue || whenFalse;
  }

  @override
  void visitIfStatement(IfStatement node) => _fork(
    _guarded(node.expression, node.caseClause),
    node.thenStatement,
    node.elseStatement,
  );

  @override
  void visitIfElement(IfElement node) => _fork(
    _guarded(node.expression, node.caseClause),
    node.thenElement,
    node.elseElement,
  );

  @override
  void visitConditionalExpression(ConditionalExpression node) => _fork(
    _condition(node.condition),
    node.thenExpression,
    node.elseExpression,
  );

  @override
  void visitWhileStatement(WhileStatement node) => _loop((head) {
    _unsafe = head;
    final (whenTrue, whenFalse) = _condition(node.condition);
    _unsafe = whenTrue;
    final (next, broke) = _iteration(node.body);
    return (next, whenFalse || broke);
  });

  @override
  void visitDoStatement(DoStatement node) => _loop((head) {
    _unsafe = head;
    final (end, broke) = _iteration(node.body);
    _unsafe = end;
    final (whenTrue, whenFalse) = _condition(node.condition);
    return (whenTrue, whenFalse || broke);
  });

  @override
  void visitForStatement(ForStatement node) {
    final parts = node.forLoopParts;
    switch (parts) {
      case ForEachParts():
        parts.iterable.accept(this);
        _forEach(node, awaited: node.awaitKeyword != null);
      case ForPartsWithDeclarations():
        parts.variables.accept(this);
        _counted(node, parts);
      case ForPartsWithExpression():
        parts.initialization?.accept(this);
        _counted(node, parts);
      case ForPartsWithPattern():
        parts.variables.accept(this);
        _counted(node, parts);
    }
  }

  void _forEach(ForStatement node, {required bool awaited}) => _loop((head) {
    _unsafe = head || awaited;
    final (next, broke) = _iteration(node.body);
    return (next, head || next || broke || awaited);
  });

  void _counted(ForStatement node, ForParts parts) => _loop((head) {
    _unsafe = head;
    final condition = parts.condition;
    final (whenTrue, whenFalse) = condition == null
        ? (head, false)
        : _condition(condition);
    _unsafe = whenTrue;
    final (next, broke) = _iteration(node.body);
    _unsafe = next;
    parts.updaters.accept(this);
    return (_unsafe, whenFalse || broke);
  });

  @override
  void visitForElement(ForElement node) {
    node.forLoopParts.accept(this);
    if (node.awaitKeyword != null) _unsafe = true;
    node.body.accept(this);
  }

  @override
  void visitSwitchStatement(SwitchStatement node) {
    node.expression.accept(this);
    final outerBreaks = _breaks;
    _breaks = false;
    var unmatched = _unsafe;
    var entered = false;
    var exit = false;
    for (final member in node.members) {
      _unsafe = unmatched;
      final (whenTrue, whenFalse) = _matched(_guardOf(member));
      unmatched = unmatched || whenFalse;
      entered = entered || whenTrue;
      if (member.statements.isEmpty && member != node.members.last) continue;
      _unsafe = entered;
      entered = false;
      member.statements.accept(this);
      exit = exit || _unsafe;
    }
    final skipped = !_coversEveryValue(node) && unmatched;
    _unsafe = exit || skipped || _breaks;
    _breaks = outerBreaks;
  }

  WhenClause? _guardOf(SwitchMember member) =>
      member is SwitchPatternCase ? member.guardedPattern.whenClause : null;

  (bool, bool) _matched(WhenClause? guard) =>
      guard == null ? (_unsafe, _unsafe) : _condition(guard.expression);

  @override
  void visitSwitchExpression(SwitchExpression node) {
    node.expression.accept(this);
    var unmatched = _unsafe;
    var exit = false;
    for (final branch in node.cases) {
      _unsafe = unmatched;
      final (whenTrue, whenFalse) = _matched(branch.guardedPattern.whenClause);
      unmatched = unmatched || whenFalse;
      _unsafe = whenTrue;
      branch.expression.accept(this);
      exit = exit || _unsafe;
    }
    _unsafe = exit;
  }

  @override
  void visitTryStatement(TryStatement node) {
    final entry = _unsafe;
    node.body.accept(this);
    var exit = _unsafe;
    final thrown = entry || _awaits(node.body);
    for (final clause in node.catchClauses) {
      _unsafe = thrown;
      clause.body.accept(this);
      exit = exit || _unsafe;
    }
    final cleanup = node.finallyBlock;
    if (cleanup != null) {
      _unsafe = thrown || node.catchClauses.any(_awaits);
      cleanup.accept(this);
    }
    _unsafe = exit;
    cleanup?.accept(this);
  }
}
