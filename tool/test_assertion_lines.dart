import 'package:analyzer/dart/ast/ast.dart';

import 'test_ast.dart';
import 'test_bodies.dart';

const _weakMatchers = {'isNotNull', 'anything', 'isNot(null)', 'isNot(isNull)'};
const _broadTypes = {'isA<Object>', 'isA<Exception>', 'isA<Error>'};
const _broadMatchers = {'anything', 'isException', 'isNotNull'};
const _asyncMatchers = {
  'completes',
  'completion',
  'emits',
  'emitsInOrder',
  'emitsError',
  'emitsDone',
  'emitsThrough',
  'emitsInAnyOrder',
  'emitsAnyOf',
  'neverEmits',
  'mayEmit',
};
const _throwsPrefix = 'throws';
const _literalMatchers = {
  'true': 'isTrue',
  'false': 'isFalse',
  'null': 'isNull',
};

String? _matcherOf(Call call) {
  final positional = call.positional;
  return positional.length < 2 ? null : positional[1].toSource();
}

List<int> weakAssertionLines(List<String> lines) {
  final source = ParsedSource(lines);
  return source.linesOf([
    for (final (call, body) in testBodies(source))
      if (_onlyWeakAssertions(body)) call.node,
  ]);
}

bool _onlyWeakAssertions(FunctionExpression body) {
  final assertions = assertionsIn(body);
  if (assertions.isEmpty) return false;
  return assertions.every((call) => _weakMatchers.contains(_matcherOf(call)));
}

List<int> broadExceptionLines(List<String> lines) {
  final source = ParsedSource(lines);
  return source.linesOf([
    for (final node in source.all<SimpleIdentifier>())
      if (node.name == 'throwsException') node,
    for (final call in source.calls)
      if (call.callee == 'throwsA' && _isBroad(call)) call.node,
  ]);
}

bool _isBroad(Call call) {
  final matcher = call.positional.firstOrNull;
  return matcher != null && _isBroadMatcher(matcher);
}

bool _isBroadMatcher(Expression matcher) {
  if (_broadMatchers.contains(matcher.toSource())) return true;
  final call = callOf(matcher);
  if (call == null) return false;
  final target = matcher is MethodInvocation ? matcher.realTarget : null;
  if (call.method == 'having' && target != null) return _isBroadMatcher(target);
  if (call.callee == 'allOf') return call.positional.every(_isBroadMatcher);
  if (call.callee == 'anyOf') return call.positional.any(_isBroadMatcher);
  return _broadTypes.contains(_typeCheck(call));
}

String? _typeCheck(Call call) {
  if (call.callee != 'isA') return null;
  return call.node.toSource().split('(').first.replaceAll(' ', '');
}

List<int> missingAssertionLines(List<String> lines) {
  final source = ParsedSource(lines);
  return source.linesOf([
    for (final (call, body) in testBodies(source))
      if (assertionsIn(body).isEmpty) call.node,
  ]);
}

List<int> tautologyLines(List<String> lines) =>
    callLines(lines, (call) => call.callee == 'expect' && _isTautology(call));

bool _isTautology(Call call) {
  if (call.positional.length < 2) return false;
  final actual = call.positional.first;
  final expected = call.positional[1].toSource();
  if (_literalMatchers[actual.toSource()] == expected) return true;
  return actual.toSource() == expected && _isPlainReference(actual);
}

bool _isPlainReference(Expression expression) =>
    nodesWithin(expression).every((node) => callOf(node) == null);

List<int> conditionalAssertionLines(List<String> lines) {
  final source = ParsedSource(lines);
  return source.linesOf([
    for (final (_, body) in testBodies(source))
      for (final node in nodesWithin(body))
        if (_isBranch(node))
          for (final call in assertionsIn(node))
            if (call.method.startsWith('expect')) call.node,
  ]);
}

bool _isBranch(AstNode node) =>
    node is IfStatement ||
    node is CatchClause ||
    node is IfElement ||
    node is SwitchMember ||
    node is SwitchExpression ||
    node is ConditionalExpression;

List<int> unawaitedMatcherLines(List<String> lines) =>
    callLines(lines, _dropsAsyncResult);

bool _dropsAsyncResult(Call call) {
  if (call.callee == 'expectLater') {
    return call.node.parent is ExpressionStatement;
  }
  if (call.callee != 'expect' || call.positional.length < 2) return false;
  final actual = call.positional.first;
  final matcher = call.positional[1];
  final name = callOf(matcher)?.callee ?? matcher.toSource();
  if (_asyncMatchers.contains(name)) return true;
  if (!name.startsWith(_throwsPrefix)) return false;
  if (actual is FunctionExpression) return actual.body.isAsynchronous;
  return _isInvocation(actual);
}

bool _isInvocation(Expression expression) =>
    expression is FunctionExpressionInvocation || callOf(expression) != null;
